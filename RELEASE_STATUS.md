# Codex Update Companion Release Status

## 한 줄 상태

기존 `v0.1.0-beta.2`는 notarized DMG로 문서화되어 있지만, 현재 working tree 변경은 이 하네스 기준으로 아직 검증되지 않았습니다.

## 현재 후보

- Version: `0.1.0-beta.2`
- Build: `not_applicable`
- Git SHA: `3f3e30a`
- Branch: `main`
- Phase: `beta_release_existing_current_changes_unverified`
- 원장: `release-ledger.yaml`

## 통과 또는 기록된 증거

- 기존 beta DMG, SHA-256, notarization, stapling 기록: `README.md`
- 빌드/테스트/번들 검증 명령 문서화: `README.md`
- GitHub Actions release gate 명령 문서화: `README.md`

## 막힌 항목

- P0: 현재 dirty changes를 `swift build`, `swift test`, bundle verification으로 재검증해야 함
- P1: 다음 beta 전 메뉴바 앱 dogfooding 필요

## 다음 행동

```bash
bash /Users/jyb-m3max/Desktop/codex/scripts/release-harness-check.sh /Users/jyb-m3max/Desktop/codex/CodexUpdateCompanion
```
