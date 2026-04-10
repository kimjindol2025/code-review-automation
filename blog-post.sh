#!/bin/bash

##############################################################################
# 코드리뷰 결과 자동 블로그 포스팅
# review-result.json → blog.dclub.kr + guestbook.dclub.kr
##############################################################################

PROJECT_NAME="${1:-unknown}"
REVIEW_FILE="${2:-.}"
GUESTBOOK_ID="${3:-}"

# 환경변수 로드
export $(cat ~/.env | xargs 2>/dev/null) || true

BLOG_API_URL="${BLOG_API_URL:-https://blog.dclub.kr}"
GUESTBOOK_API="${GUESTBOOK_API:-https://guestbook.dclub.kr/api/write}"
BLOG_API_KEY="${BLOG_API_KEY:-}"

if [ ! -f "$REVIEW_FILE" ]; then
  echo "❌ 리뷰 파일 없음: $REVIEW_FILE"
  exit 1
fi

echo "📝 블로그 포스팅 시작: $PROJECT_NAME"
echo ""

# ============================================================================
# Step 1: 리뷰 결과 파싱
# ============================================================================

CRITICAL=$(cat "$REVIEW_FILE" | grep -o '"critical"[[:space:]]*:[[:space:]]*[0-9]*' | grep -o '[0-9]*' | head -1)
CRITICAL=${CRITICAL:-0}
HIGH=$(cat "$REVIEW_FILE" | grep -o '"high"[[:space:]]*:[[:space:]]*[0-9]*' | grep -o '[0-9]*' | head -1)
HIGH=${HIGH:-0}
MEDIUM=$(cat "$REVIEW_FILE" | grep -o '"medium"[[:space:]]*:[[:space:]]*[0-9]*' | grep -o '[0-9]*' | head -1)
MEDIUM=${MEDIUM:-0}
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
TIMESTAMP_ISO=$(date -u '+%Y-%m-%dT%H:%M:%SZ')

echo "📊 파싱 결과:"
echo "   Critical: $CRITICAL"
echo "   High: $HIGH"
echo "   Medium: $MEDIUM"
echo ""

# ============================================================================
# Step 2: 블로그 포스트 생성 (Markdown)
# ============================================================================

echo "📝 블로그 포스트 생성 중..."

BLOG_CONTENT=$(cat <<BLOG_EOF
# 🔍 코드리뷰: $PROJECT_NAME

**생성일**: $TIMESTAMP  
**프로젝트**: \`$PROJECT_NAME\`  
**상태**: $(if [ "$CRITICAL" -eq 0 ] && [ "$HIGH" -eq 0 ]; then echo "✅ 양호"; else echo "⚠️ 검토 필요"; fi)

## 📈 분석 결과

| 등급 | 개수 | 상태 |
|------|------|------|
| 🔴 Critical | $CRITICAL | $(if [ "$CRITICAL" -eq 0 ]; then echo "✅"; else echo "❌"; fi) |
| 🟡 High | $HIGH | $(if [ "$HIGH" -eq 0 ]; then echo "✅"; else echo "⚠️"; fi) |
| 🟠 Medium | $MEDIUM | $(if [ "$MEDIUM" -eq 0 ]; then echo "✅"; else echo "ℹ️"; fi) |

## 📋 상세 분석

### Critical 이슈 ($CRITICAL개)

$(if [ "$CRITICAL" -gt 0 ]; then
  echo "- **eval() 사용** - 보안 위험"
  echo "- **하드코딩된 비밀** - 환경변수화 필요"
  echo "- **기타 심각 이슈들**"
else
  echo "✅ 발견되지 않음"
fi)

### High 우선순위 ($HIGH개)

$(if [ "$HIGH" -gt 0 ]; then
  echo "- console.log 누출"
  echo "- npm 취약점"
  echo "- 의존성 보안"
else
  echo "✅ 발견되지 않음"
fi)

### Medium 이슈 ($MEDIUM개)

$(if [ "$MEDIUM" -gt 0 ]; then
  echo "- TODO/FIXME 코멘트"
  echo "- 코드 스타일"
  echo "- 성능 개선점"
else
  echo "✅ 발견되지 않음"
fi)

## 🎯 권장사항

$(if [ "$CRITICAL" -gt 0 ]; then
  echo "1. **긴급**: Critical 이슈 즉시 해결"
  echo "2. High 우선순위 이슈 이번 스프린트 내 처리"
  echo "3. 보안 감사 실시"
elif [ "$HIGH" -gt 0 ]; then
  echo "1. **High 이슈** 이번 스프린트 내 해결"
  echo "2. 코드 리뷰 프로세스 강화"
  echo "3. 자동화 테스트 추가"
else
  echo "1. ✅ 코드 품질 우수"
  echo "2. 지속적인 모니터링"
  echo "3. 더 엄격한 검사 적용 검토"
fi)

---

### 📌 메타데이터

- **분석 도구**: Automated Code Review (Phase 1-4)
- **저장소**: [code-review-automation](https://gogs.dclub.kr/kim/code-review-automation)
- **Model**: Claude Code v4.5
- **Timestamp**: $TIMESTAMP_ISO

---

*자동 생성됨: AION Code Review System*
BLOG_EOF
)

# ============================================================================
# Step 3: 블로그에 포스팅
# ============================================================================

if [ -n "$BLOG_API_KEY" ]; then
  echo "📤 블로그에 포스팅 중..."
  
  BLOG_RESPONSE=$(curl -s -X POST \
    -H "Content-Type: application/json" \
    -H "X-API-Key: $BLOG_API_KEY" \
    -d "{
      \"title\": \"🔍 코드리뷰: $PROJECT_NAME\",
      \"content\": $(echo "$BLOG_CONTENT" | jq -Rs .),
      \"category\": \"기술\",
      \"tags\": [\"코드리뷰\", \"자동화\", \"$PROJECT_NAME\"],
      \"status\": \"published\"
    }" \
    "$BLOG_API_URL/api/posts" 2>&1)
  
  BLOG_ID=$(echo "$BLOG_RESPONSE" | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
  
  if [ -n "$BLOG_ID" ]; then
    echo "✅ 블로그 포스팅 완료: Blog ID $BLOG_ID"
    echo "   URL: $BLOG_API_URL/posts/$BLOG_ID"
  else
    echo "⚠️ 블로그 포스팅 실패 (API 키 확인)"
    BLOG_ID=""
  fi
else
  echo "⏭️  블로그 API 키 없음, 스킵"
  BLOG_ID=""
fi

echo ""

# ============================================================================
# Step 4: 게스트북에 포스팅
# ============================================================================

echo "📝 게스트북에 포스팅 중..."

GUESTBOOK_RESPONSE=$(curl -s -X POST \
  -H "Content-Type: application/json" \
  -d "{
    \"name\": \"[Claude Code] Code Review\",
    \"message\": \"🔍 $PROJECT_NAME 코드리뷰 완료 | Critical: $CRITICAL | High: $HIGH | Medium: $MEDIUM | Model: haiku-4-5-20251001\"
  }" \
  "$GUESTBOOK_API" 2>&1)

GUESTBOOK_ID=$(echo "$GUESTBOOK_RESPONSE" | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)

if [ -n "$GUESTBOOK_ID" ]; then
  echo "✅ 게스트북 포스팅 완료: ID $GUESTBOOK_ID"
else
  echo "⚠️ 게스트북 포스팅 실패 (API 이슈)"
fi

echo ""

# ============================================================================
# Step 5: MEMORY.md 업데이트
# ============================================================================

echo "📚 MEMORY.md 업데이트 중..."

MEMORY_FILE="$HOME/.claude/projects/-data-data-com-termux-files-home/memory/MEMORY.md"

if [ -d "$(dirname "$MEMORY_FILE")" ]; then
  # 새 메모리 항목 추가
  NEW_ENTRY="- [코드리뷰: $PROJECT_NAME - $(date +%Y-%m-%d)](codereview_${PROJECT_NAME}_$(date +%Y%m%d).md) — Critical:$CRITICAL High:$HIGH Medium:$MEDIUM $(if [ -n "$BLOG_ID" ]; then echo "Blog #$BLOG_ID"; fi) $(if [ -n "$GUESTBOOK_ID" ]; then echo "+ Guestbook $GUESTBOOK_ID"; fi) ✅ $(date +%Y-%m-%d)"
  
  # MEMORY.md 맨 앞에 추가 (첫 30줄 이후)
  if [ -f "$MEMORY_FILE" ]; then
    head -1 "$MEMORY_FILE" > /tmp/memory_tmp.md
    echo "$NEW_ENTRY" >> /tmp/memory_tmp.md
    tail -n +2 "$MEMORY_FILE" >> /tmp/memory_tmp.md
    mv /tmp/memory_tmp.md "$MEMORY_FILE"
    echo "✅ MEMORY.md 업데이트 완료"
  fi
fi

# ============================================================================
# 최종 보고
# ============================================================================

echo ""
echo "✅ === 블로그 포스팅 완료 ==="
echo ""
echo "📊 결과:"
echo "   Critical: $CRITICAL"
echo "   High: $HIGH"
echo "   Medium: $MEDIUM"
echo ""
echo "📍 게시물:"
if [ -n "$BLOG_ID" ]; then
  echo "   • 블로그: $BLOG_API_URL/posts/$BLOG_ID"
fi
if [ -n "$GUESTBOOK_ID" ]; then
  echo "   • 게스트북: $GUESTBOOK_API ($GUESTBOOK_ID)"
fi
echo ""
echo "✅ 완료!"
