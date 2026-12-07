# Architect [DISCOVERED]
- Signals (PhotoKit, thumbnail, 3 video frames, Vision) -> pure `Services/MonsterClassifier.swift` -> verdict + reasons.
- Pure-Foundation files run on Linux via tools/swift_harness/run.sh; app-only code is compiled by CI only.
- A model would replace a signal, not the classifier (see .agents/skills/coreml-model-swap).
