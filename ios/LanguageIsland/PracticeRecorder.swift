import AVFoundation
import Foundation
import Observation

@MainActor
@Observable
final class PracticeRecorder {
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private(set) var isRecording = false
    private(set) var hasRecording = false
    private(set) var status = "录音仅保存在本机。"

    private var recordingURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("language-island-practice.m4a")
    }

    func start() {
        guard !isRecording else { return }
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard let self else { return }
                guard granted else {
                    self.status = "未获得麦克风权限，请在系统设置中允许录音。"
                    return
                }
                do {
                    let session = AVAudioSession.sharedInstance()
                    try session.setCategory(.playAndRecord, mode:.default, options:[.defaultToSpeaker,.allowBluetooth,.allowBluetoothA2DP])
                    try session.setActive(true)
                    let settings: [String: Any] = [
                        AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                        AVSampleRateKey: 44100,
                        AVNumberOfChannelsKey: 1,
                        AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
                    ]
                    self.recorder = try AVAudioRecorder(url:self.recordingURL,settings:settings)
                    self.recorder?.record()
                    self.isRecording = true
                    self.status = "正在录音…"
                } catch {
                    self.status = "无法开始录音，请检查设备麦克风设置。"
                }
            }
        }
    }

    func stop() {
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
            try session.setCategory(.playback,mode:.default,options:[.defaultToSpeaker,.allowBluetoothA2DP])
            try session.setActive(true)
            player = try AVAudioPlayer(contentsOf:recordingURL)
            player?.play()
            status = "正在播放你的录音。"
        } catch {
            status = "录音播放失败，请重新录制。"
        }
    }

    func delete() {
        stop()
        player?.stop()
        player = nil
        try? FileManager.default.removeItem(at:recordingURL)
        hasRecording = false
        status = "录音已删除。"
    }
}
