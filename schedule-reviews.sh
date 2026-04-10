#!/bin/bash

##############################################################################
# 정기 코드 리뷰 스케줄러
# 주간 자동 코드 리뷰 + 블로그 포스팅
##############################################################################

# 환경변수 로드
export $(cat ~/.env | xargs 2>/dev/null) || true

PROJECTS=(
  "freelang-v9:https://gogs.dclub.kr/kim/freelang-v9.git"
  "code-review-automation:https://gogs.dclub.kr/kim/code-review-automation.git"
  "ci-cd-webhook:https://gogs.dclub.kr/kim/ci-cd-webhook.git"
)

WORK_DIR="$HOME/ci-cd-scheduled"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

mkdir -p "$WORK_DIR"

echo "📅 === 정기 코드 리뷰 스케줄 시작 ==="
echo "시간: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

# ============================================================================
# 각 프로젝트별 리뷰 실행
# ============================================================================

for PROJECT in "${PROJECTS[@]}"; do
  IFS=':' read -r NAME URL <<< "$PROJECT"
  BUILD_ID="scheduled-$(date +%Y%m%d_%H%M%S)-$NAME"
  
  echo "🔍 리뷰: $NAME"
  
  # 파이프라인 실행 (백그라운드)
  bash "$SCRIPT_DIR/full-pipeline.sh" "$URL" "$WORK_DIR" "$BUILD_ID" &
  
  sleep 2  # 동시 실행 제어
done

# 모든 백그라운드 작업 완료 대기
wait

echo ""
echo "✅ 정기 리뷰 완료"
echo "📁 결과: $WORK_DIR"
