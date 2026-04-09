#!/bin/bash

##############################################################################
# Advanced Code Review + CI/CD Integration (Phase 2-3)
# 동적 분석 + 자동 보고서 생성
##############################################################################

set -e

PROJECT_NAME="${1:-unknown}"
BUILD_DIR="${2:-.}"
REPORT_DIR="${3:-$HOME/.code-review-reports}"

mkdir -p "$REPORT_DIR"

# 보고서 파일명
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
REPORT_FILE="$REPORT_DIR/${PROJECT_NAME}_${TIMESTAMP}.json"

cd "$BUILD_DIR" || exit 1

echo "📋 코드 리뷰 시작: $PROJECT_NAME"
echo "📂 경로: $BUILD_DIR"
echo "📄 보고서: $REPORT_FILE"
echo ""

# ============================================================================
# 1. 메트릭 수집
# ============================================================================

collect_metrics() {
  local files_count=$(find . -type f \( -name "*.js" -o -name "*.ts" -o -name "*.py" -o -name "*.fl" \) 2>/dev/null | grep -v node_modules | wc -l)
  local lines_count=$(find . -type f \( -name "*.js" -o -name "*.ts" -o -name "*.py" -o -name "*.fl" \) 2>/dev/null | grep -v node_modules | xargs wc -l 2>/dev/null | tail -1 | awk '{print $1}')
  
  echo "$files_count $lines_count"
}

# ============================================================================
# 2. 정적 분석 (기존)
# ============================================================================

run_static_analysis() {
  local critical=0
  local high=0
  local medium=0
  
  # Security issues
  if grep -r "eval(" --include="*.js" --include="*.ts" . 2>/dev/null | grep -v node_modules | wc -l | grep -vE "^0$" > /dev/null 2>&1; then
    ((critical++))
  fi
  
  echo "$critical $high $medium"
}

# ============================================================================
# 3. 동적 분석 (테스트)
# ============================================================================

run_dynamic_analysis() {
  local test_result="SKIP"
  local test_count=0
  local pass_count=0
  
  if [ -f "package.json" ] && command -v npm &> /dev/null; then
    if npm test 2>&1 | tee /tmp/test-output.txt > /dev/null; then
      test_result="PASS"
      pass_count=$(grep -oE "Tests?:.*passed|[0-9]+ passed" /tmp/test-output.txt 2>/dev/null | grep -oE "[0-9]+" | head -1 || echo "0")
      test_count=$pass_count
    else
      test_result="FAIL"
      test_count=$(grep -oE "[0-9]+ test" /tmp/test-output.txt 2>/dev/null | grep -oE "[0-9]+" | head -1 || echo "0")
    fi
  fi
  
  echo "$test_result $test_count $pass_count"
}

# ============================================================================
# 4. 보고서 생성
# ============================================================================

generate_report() {
  local metrics=($1)
  local static=($2)
  local dynamic=($3)
  
  local files_count=${metrics[0]}
  local lines_count=${metrics[1]}
  local critical=${static[0]}
  local test_result=${dynamic[0]}
  local test_count=${dynamic[1]}
  
  cat > "$REPORT_FILE" << REPORT_EOF
{
  "project": "$PROJECT_NAME",
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "metrics": {
    "files": $files_count,
    "lines": $lines_count
  },
  "static_analysis": {
    "critical": $critical,
    "status": "$([ $critical -eq 0 ] && echo 'PASS' || echo 'REVIEW')"
  },
  "dynamic_analysis": {
    "tests": "$test_result",
    "count": $test_count
  },
  "overall_status": "$([ $critical -eq 0 ] && [ "$test_result" != "FAIL" ] && echo '✅ PASS' || echo '⚠️ REVIEW')"
}
REPORT_EOF

  echo "✅ 보고서 생성 완료"
  cat "$REPORT_FILE" | jq .
}

# ============================================================================
# 메인 실행
# ============================================================================

METRICS=$(collect_metrics)
STATIC=$(run_static_analysis)
DYNAMIC=$(run_dynamic_analysis)

generate_report "$METRICS" "$STATIC" "$DYNAMIC"

echo ""
echo "📊 리뷰 완료!"
echo "📂 보고서: $REPORT_FILE"
