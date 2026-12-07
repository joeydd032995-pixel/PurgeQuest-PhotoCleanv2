# Architect: gallery-wanderer
Single change point: MonsterClassifier final fallback. New enum case flows through MonsterType computed properties; quests/bonuses are type-keyed. Failure mode: non-exhaustive switch => compile error (caught by CI). See ADR-001.
