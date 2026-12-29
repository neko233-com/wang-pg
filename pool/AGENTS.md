# wang-pg-pool agent instructions

Load [.agents/skills/wang-pg-pool/SKILL.md](.agents/skills/wang-pg-pool/SKILL.md)
for APIs, exact dependency admission and focused gates. Do not expose raw
Session/transport/credentials/slot-generation fields. Keep single-owner,
bounded no-wait/no-replay semantics. Never run tests against user databases.
