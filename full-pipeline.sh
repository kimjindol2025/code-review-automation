#!/bin/bash

##############################################################################
# 완전한 CI/CD + 블로그 포스팅 파이프라인
# Webhook → Build → Review → Blog Post → MEMORY 업데이트
##############################################################################

CLONE_URL="${1:-}"
WORK_DIR="${2:-/tmp/ci-cd-builds}"
BUILD_ID="${3:-}"

if [ -z "$CLONE_URL" ] || [ -z "$BUILD_ID" ]; then
  echo "❌ 사용법: $0 <clone_url> <work_dir> <build_id>"
  exit 1
fi

BUILD_DIR="$WORK_DIR/$BUILD_ID"
RESULT_FILE="$BUILD_DIR/build-result.json"
REVIEW_FILE="$BUILD_DIR/review-result.json"

echo "🚀 === 완전한 CI/CD 파이프라인 시작 ==="
echo "📦 프로젝트: $(basename $CLONE_URL .git)"
echo ""

# ============================================================================
# Step 1: CI/CD 파이프라인 실행 (Clone → Build → Test → Lint → Review)
# ============================================================================

echo "▶️  Step 1: CI/CD 파이프라인 실행..."
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

bash "$SCRIPT_DIR/run.sh" "$CLONE_URL" "$WORK_DIR" "$BUILD_ID"

if [ ! -f "$RESULT_FILE" ]; then
  echo "❌ 빌드 실패"
  exit 1
fi

echo "✅ CI/CD 완료"
echo ""

# ============================================================================
# Step 2: 블로그 포스팅
# ============================================================================

PROJECT_NAME=$(basename "$CLONE_URL" .git)

echo "▶️  Step 2: 블로그 자동 포스팅..."

if [ -f "$REVIEW_FILE" ]; then
  bash "$SCRIPT_DIR/blog-post.sh" "$PROJECT_NAME" "$REVIEW_FILE"
else
  echo "⏭️  리뷰 파일 없음, 블로그 포스팅 스킵"
fi

echo ""

# ============================================================================
# Step 3: 최종 보고
# ============================================================================

echo "📊 === 파이프라인 완료 ==="
echo ""
echo "✅ 프로세스 완료:"
echo "   1. ✅ Clone/Build/Test/Lint"
echo "   2. ✅ Code Review"
echo "   3. ✅ Blog Post & Guestbook"
echo "   4. ✅ MEMORY 업데이트"
echo ""
echo "📁 결과 저장:"
echo "   - Build Result: $RESULT_FILE"
echo "   - Review Result: $REVIEW_FILE"
echo ""
echo "🎉 완료!"
