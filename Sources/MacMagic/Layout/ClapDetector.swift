import AVFoundation

/// AVAudioEngine 기반 박수(clap) 감지기
/// Python clap_detector.py 로직을 Swift로 이식
class ClapDetector {

    // MARK: - Configuration (변경 가능)
    var threshold:  Float        = 0.3   // RMS 임계값
    var maxGap:     TimeInterval = 0.8   // 두 박수 사이 최대 허용 간격
    var refractory: TimeInterval = 0.12  // 연속 소음 중복 감지 방지
    var cooldown:   TimeInterval = 2.0   // 트리거 후 재트리거 대기 시간
    /// 배경음 대비 박수 소리의 최소 배율 (음악 오감지 방지)
    var relativeThreshold: Float = 2.0

    // MARK: - Callbacks
    var onDoubleClap: (() -> Void)?

    // MARK: - Private state
    private let engine = AVAudioEngine()
    private var clapCount      = 0
    private var lastClapTime   = Date.distantPast
    private var lastSoundTime  = Date.distantPast
    private var lastTriggerTime = Date.distantPast
    private let lock = NSLock()
    /// 지속적 배경음 수준 추적 (느린 지수이동평균)
    private var backgroundRMS: Float = 0
    /// 사운드 재생 중 박수 감지 억제 종료 시각
    private var suppressedUntil: Date = .distantPast

    // MARK: - Start / Stop

    func start() {
        let inputNode = engine.inputNode
        let format    = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.processBuffer(buffer)
        }

        do {
            try engine.start()
            print("[ClapDetector] 박수 감지 시작 (threshold=\(threshold))")
        } catch {
            print("[ClapDetector] AVAudioEngine 시작 실패: \(error)")
        }
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }

    func updateThreshold(_ value: Float) {
        threshold = value
    }

    func suppressUntil(_ date: Date) {
        lock.lock(); suppressedUntil = date; lock.unlock()
    }

    // MARK: - Audio processing

    private func processBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let data = buffer.floatChannelData?[0] else { return }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return }

        // RMS 계산
        var sum: Float = 0
        for i in 0..<count { sum += data[i] * data[i] }
        let rms = (sum / Float(count)).squareRoot()

        // 배경음 수준 업데이트 (alpha=0.02 → 약 1~2초 시상수)
        // threshold 체크 전에 업데이트해야 조용한 구간도 반영됨
        backgroundRMS = backgroundRMS * 0.98 + rms * 0.02

        guard rms >= threshold else { return }

        // 배경음 대비 상대 임계값 체크: 음악처럼 지속적으로 큰 소리는 제외
        guard rms >= backgroundRMS * relativeThreshold else { return }

        let now = Date()
        lock.lock()
        defer { lock.unlock() }

        // 쿨다운 / 불응기 / 사운드 재생 중 억제 체크
        guard now.timeIntervalSince(lastTriggerTime) >= cooldown   else { return }
        guard now.timeIntervalSince(lastSoundTime)   >= refractory else { return }
        guard now >= suppressedUntil                               else { return }

        lastSoundTime = now

        // 간격 초과 → 카운트 리셋
        if now.timeIntervalSince(lastClapTime) > maxGap {
            clapCount = 0
        }

        clapCount   += 1
        lastClapTime = now
        print("  [\(clapCount)] 박수 감지 (rms=\(String(format: "%.3f", rms)))")

        if clapCount == 2 {
            let captured = now
            let gap      = maxGap

            DispatchQueue.main.asyncAfter(deadline: .now() + gap) { [weak self] in
                guard let self else { return }
                self.lock.lock()
                defer { self.lock.unlock() }

                // 이미 트리거됐거나 더 늦은 클랩이 발생한 경우 무시
                guard self.lastTriggerTime < captured else { return }

                self.clapCount       = 0
                self.lastClapTime    = .distantPast
                self.lastTriggerTime = Date()

                DispatchQueue.main.async { [weak self] in
                    self?.onDoubleClap?()
                }
            }
        }
    }

    deinit { stop() }
}
