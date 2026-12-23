import AVFoundation
import Foundation
import Observation

@MainActor
@Observable
final class PracticeRecorder {
    private var recorder: AVAudioRecorder?
    private var permissionRequestID: UUID?
    private var player: AVAudioPlayer?
    private(set) var isRecording = false
    private(set) var hasRecording = false
    private(set) var status = "录音仅保存在本机。"

    private var recordingURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("language-island-practice.m4a")
    }

    init() {
        hasRecording = FileManager.default.fileExists(atPath: recordingURL.path)
    }

    func start() {
        guard !isRecording, permissionRequestID == nil else { return }
        let requestID = UUID()
        permissionRequestID = requestID
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard let self, self.permissionRequestID == requestID else { return }
                self.permissionRequestID = nil
                guard granted else {
                    self.status = "未获得麦克风权限，请在系统设置中允许录音。"
                    return
                }
                do {
                    self.stopPlayback()
                    let session = AVAudioSession.sharedInstance()
                    try session.setCategory(.playAndRecord, mode:.default, options:[.defaultToSpeaker,.allowBluetooth,.allowBluetoothA2DP])
                    try session.setActive(true)
                    let settings: [String: Any] = [
                        AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                        AVSampleRateKey: 44100,
                        AVNumberOfChannelsKey: 1,
                        AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
                    ]
                    let recorder = try AVAudioRecorder(url: self.recordingURL, settings: settings)
                    guard recorder.record() else {
                        self.status = "设备未能开始录音，请重试。"
                        return
                    }
                    self.recorder = recorder
                    self.isRecording = true
                    self.status = "正在录音…"
                } catch {
                    self.status = "无法开始录音，请检查设备麦克风设置。"
                }
            }
        }
    }

    func stop() {
        permissionRequestID = nil
        guard isRecording else { return }
        recorder?.stop()
        recorder = nil
        isRecording = false
        hasRecording = FileManager.default.fileExists(atPath:recordingURL.path)
        status = hasRecording ? "录音已保存在本机。" : "没有录音文件。"
    }

    func play() {
        guard hasRecording else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback,mode:.default,options:[])
            try session.setActive(true)
            let player = try AVAudioPlayer(contentsOf: recordingURL)
            guard player.play() else {
                status = "录音播放失败，请重试。"
                return
            }
            self.player = player
            status = "正在播放你的录音。"
        } catch {
            status = "录音播放失败，请重新录制。"
        }
    }

    func stopPlayback() {
        player?.stop()
        player = nil
    }

    func delete() {
        stop()
        stopPlayback()
        do {
            try FileManager.default.removeItem(at: recordingURL)
            status = "录音已删除。"
        } catch {
            status = "无法删除录音，请重试。"
        }
        hasRecording = FileManager.default.fileExists(atPath: recordingURL.path)
    }
}
