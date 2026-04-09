# Code Review Automation

자동 코드 리뷰 시스템 (Phase 1-4)

## 파일 설명

- **review.sh**: 정적/동적 분석 (105줄)
- **review-advanced.sh**: 고급 분석 및 메트릭 수집 (150줄)
- **auto-review.sh**: Gogs 통합 및 배포 (110줄)

## 사용 방법

```bash
bash review.sh <build_dir> <report_file>
bash review-advanced.sh <project_name> <build_dir> <report_dir>
bash auto-review.sh <project_name> <build_dir>
```

## Phase 별 기능

- Phase 1: 정적 분석 (eval, console.log, TODO/FIXME, 보안)
- Phase 2: 동적 분석 (테스트, 타입 검사, 의존성)
- Phase 3: CI/CD 통합 (Webhook, 자동 실행)
- Phase 4: 보고서 생성 (JSON, Markdown, Gogs Issue)

---
생성: 2026-04-10 | Claude Code

