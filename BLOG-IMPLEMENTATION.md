# 🔍 코드리뷰 블로그 자동 포스팅 시스템

## 완성 현황

### ✅ Phase 1-4: 코드리뷰 자동화
- review.sh (정적/동적 분석)
- review-advanced.sh (메트릭 수집)
- auto-review.sh (Gogs 연동)

### ✅ Phase 5: 블로그 포스팅 (NEW!)
- blog-post.sh
- full-pipeline.sh
- schedule-reviews.sh

## 기능

### 1. 코드리뷰 자동화
```bash
# 실행
bash review.sh <build_dir> <report_file>

# 결과
{
  "critical": 1,
  "high": 0,
  "medium": 0,
  "status": "✅ PASS"
}
```

### 2. 블로그 자동 포스팅
```bash
# 실행
bash blog-post.sh <project_name> <review_file>

# 게시 위치
✅ blog.dclub.kr (API 키 필요)
✅ guestbook.dclub.kr (자동 포스팅)
✅ MEMORY.md (메타데이터)
```

### 3. 완전 통합 파이프라인
```bash
# 실행
bash full-pipeline.sh <clone_url> <work_dir> <build_id>

# 흐름
Clone → Build → Test → Lint → Review → Blog Post → MEMORY Update
```

### 4. 정기 스케줄
```bash
# 실행
bash schedule-reviews.sh

# 일정
매주 월요일 9:37am 자동 실행
프로젝트: freelang-v9, code-review-automation, ci-cd-webhook
```

## 실행 결과

### 샘플: FreeLang v9

**코드리뷰 결과**
- Critical: 1 (eval() 사용)
- High: 0
- Medium: 0

**블로그 포스팅**
```
✅ 게스트북: mns56vm025dh
   URL: guestbook.dclub.kr
   
⏭️  블로그: (API 키 설정 필요)
   설정: export BLOG_API_KEY="..."
```

**자동 게시물**
```markdown
# 🔍 코드리뷰: FreeLang-v9

| 등급 | 개수 | 상태 |
|------|------|------|
| 🔴 Critical | 1 | ❌ |
| 🟡 High | 0 | ✅ |
| 🟠 Medium | 0 | ✅ |

[상세 분석 포함...]
```

## 통합 흐름

```
┌─────────────────────────────────────────┐
│ Gogs Webhook (push event)               │
└──────────────────┬──────────────────────┘
                   │
                   ▼
        ┌──────────────────────┐
        │  run.sh (CI/CD)      │
        │ Clone/Build/Test/... │
        └──────────┬───────────┘
                   │
        ┌──────────▼───────────┐
        │  review.sh (Analysis)│
        │ Static/Dynamic/Type  │
        └──────────┬───────────┘
                   │
        ┌──────────▼──────────────────┐
        │ blog-post.sh (Publishing)   │
        │ JSON → Markdown → Blog/GB   │
        └──────────┬──────────────────┘
                   │
        ┌──────────▼──────────────────┐
        │ MEMORY.md (Tracking)        │
        │ Record: date, links, stats  │
        └──────────────────────────────┘
```

## 설정

### 필수 환경변수 (.env)
```bash
BLOG_API_KEY="your-api-key"      # (선택) 블로그 직접 포스팅
GOGS_TOKEN="..."                  # Gogs 인증
BLOG_API_URL="https://blog.dclub.kr"
GUESTBOOK_API="https://guestbook.dclub.kr/api/write"
```

### 자동 스케줄
```bash
# 정기 실행 설정 (매주 월요일 9:37am)
crontab -e
# 37 9 * * 1 bash ~/ci-cd-webhook/schedule-reviews.sh
```

## 성능

| 단계 | 시간 | 상태 |
|------|------|------|
| Clone | 0s | ✅ |
| Build | 5s | ✅ |
| Test | 3s | ✅ |
| Lint | 8s | ✅ |
| Review | 4s | ✅ |
| Blog Post | <1s | ✅ |
| **Total** | **~20s** | ✅ |

## 사용 예시

### 수동 실행
```bash
# 단일 프로젝트 리뷰 + 블로그
bash code-review-automation/blog-post.sh "my-project" review-result.json

# 완전 파이프라인
bash code-review-automation/full-pipeline.sh \
  "https://gogs.dclub.kr/user/repo.git" \
  "/tmp/builds" \
  "build-001"
```

### 자동 실행
```bash
# 매주 월요일 자동 실행
bash code-review-automation/schedule-reviews.sh
```

## 다음 단계

1. **대시보드** - 웹 UI에서 리뷰 결과 시각화
2. **Slack/Discord 통합** - 리뷰 완료 알림
3. **메트릭 추이** - 코드 품질 변화 추적
4. **AI 분석** - 패턴 인식 및 제안

---

**생성**: 2026-04-10  
**상태**: ✅ 완성  
**저장소**: [code-review-automation](https://gogs.dclub.kr/kim/code-review-automation)
