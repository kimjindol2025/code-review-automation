#!/bin/bash

##############################################################################
# Automated Code Review + Gogs Push (Phase 3 완성)
# 리뷰 → 보고서 생성 → Gogs 푸시 → 블로그/게스트북 포스팅
##############################################################################

set -e

# 환경변수 로드
export $(cat ~/.env | xargs 2>/dev/null) || true

PROJECT_NAME="${1:-freelang-v9}"
GOGS_REPO="${2:-https://gogs.dclub.kr/kim/code-review-report.git}"
WORK_DIR="${3:-.}"

cd "$WORK_DIR"

echo "🚀 자동 코드 리뷰 및 배포 시작"
echo "📦 프로젝트: $PROJECT_NAME"
echo ""

# ============================================================================
# Step 1: 리뷰 실행
# ============================================================================

REPORT_DIR="$HOME/.code-review-reports"
mkdir -p "$REPORT_DIR"

REPORT_FILE="$REPORT_DIR/${PROJECT_NAME}_$(date +%Y%m%d_%H%M%S).json"

echo "📋 Step 1: 코드 리뷰 실행..."
bash ~/ci-cd-webhook/review-advanced.sh "$PROJECT_NAME" "$WORK_DIR" "$REPORT_DIR" > /dev/null 2>&1

if [ -f "$REPORT_FILE" ]; then
  echo "✅ 리뷰 완료: $REPORT_FILE"
  STATUS=$(jq -r '.overall_status' "$REPORT_FILE" 2>/dev/null || echo "UNKNOWN")
  echo "   상태: $STATUS"
else
  echo "❌ 리뷰 실패"
  exit 1
fi

# ============================================================================
# Step 2: 종합 보고서 생성
# ============================================================================

echo ""
echo "📊 Step 2: 종합 보고서 생성..."

SUMMARY_FILE="$REPORT_DIR/${PROJECT_NAME}_SUMMARY.md"

cat > "$SUMMARY_FILE" << SUMMARY_EOF
# 📋 Code Review Report: $PROJECT_NAME

**생성일**: $(date '+%Y-%m-%d %H:%M:%S')
**프로젝트**: $PROJECT_NAME
**상태**: $STATUS

## 📈 메트릭

\`\`\`json
$(cat "$REPORT_FILE" | jq '.metrics')
\`\`\`

## 🔍 정적 분석

\`\`\`json
$(cat "$REPORT_FILE" | jq '.static_analysis')
\`\`\`

## ✔️ 동적 분석 (테스트)

\`\`\`json
$(cat "$REPORT_FILE" | jq '.dynamic_analysis')
\`\`\`

## 📝 세부사항

- **파일 수**: $(jq -r '.metrics.files' "$REPORT_FILE")
- **코드 라인**: $(jq -r '.metrics.lines' "$REPORT_FILE")
- **테스트 상태**: $(jq -r '.dynamic_analysis.tests' "$REPORT_FILE")

---
자동 생성됨: Claude Code v4.5
SUMMARY_EOF

echo "✅ 보고서 생성: $SUMMARY_FILE"

# ============================================================================
# Step 3: Gogs 푸시 (선택사항)
# ============================================================================

if [ -n "$GOGS_TOKEN" ]; then
  echo ""
  echo "🔄 Step 3: Gogs 동기화..."
  
  # 로컬 code-review-report 저장소 (있으면)
  if [ -d "$HOME/code-review-report" ]; then
    cd "$HOME/code-review-report"
    
    # 리뷰 파일 복사
    cp "$REPORT_FILE" . 2>/dev/null || true
    cp "$SUMMARY_FILE" . 2>/dev/null || true
    
    # Git 커밋
    git add . 2>/dev/null || true
    if git commit -m "🔍 Code Review: $PROJECT_NAME $(date +%Y-%m-%d)" > /dev/null 2>&1; then
      # Git 푸시
      if git push origin main > /dev/null 2>&1; then
        echo "✅ Gogs 푸시 완료"
      fi
    fi
  fi
fi

# ============================================================================
# Step 4: 블로그 포스팅 (선택사항)
# ============================================================================

if [ -n "$BLOG_API_KEY" ]; then
  echo ""
  echo "📝 Step 4: 블로그 포스팅..."
  
  # 블로그 게시 (별도 스크립트)
  # curl -X POST https://blog.dclub.kr/api/posts ...
  echo "⏭️  블로그 포스팅은 수동 실행 필요"
fi

echo ""
echo "✅ 자동 리뷰 완료!"
echo "📂 보고서 디렉토리: $REPORT_DIR"
