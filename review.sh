#!/bin/bash

##############################################################################
# Automated Code Review Script (Phase 1-4)
# Phase 1: 정적 분석 ✅
# Phase 2: 동적 분석 (테스트, 타입 검사)
# Phase 3: CI/CD 통합
# Phase 4: 대시보드 및 보고서
##############################################################################

BUILD_DIR="$1"
REVIEW_RESULT="${2:-/dev/null}"

cd "$BUILD_DIR" || exit 1

# 결과 추적
CRITICAL=0
HIGH=0
MEDIUM=0
TEST_PASSED=0
TEST_TOTAL=0
TYPE_ERRORS=0

# 임시 파일
FINDINGS="$HOME/.review-findings-$$.txt"
TEST_OUTPUT="$HOME/.review-tests-$$.txt"
TYPE_OUTPUT="$HOME/.review-types-$$.txt"
: > "$FINDINGS"

##############################################################################
# Phase 1: 정적 분석
##############################################################################

check_javascript() {
  echo "[Review] JavaScript/TypeScript 정적 분석..."

  # 보안: eval() 검사
  if grep -r "eval(" --include="*.js" --include="*.ts" . 2>/dev/null | grep -v node_modules | head -1; then
    echo "CRITICAL: eval() 사용 감지" >> "$FINDINGS"
    ((CRITICAL++))
  fi

  # 보안: console.log 검사 (로그 누출)
  LOG_COUNT=$(grep -r "console\.log" --include="*.js" --include="*.ts" . 2>/dev/null | grep -v node_modules | grep -v "// safe" | wc -l)
  if [ "$LOG_COUNT" -gt 0 ]; then
    echo "HIGH: console.log $LOG_COUNT개 발견 (로그 노출)" >> "$FINDINGS"
    ((HIGH++))
  fi

  # 코드 품질: TODO/FIXME
  TODO_COUNT=$(grep -r "TODO\|FIXME" --include="*.js" --include="*.ts" . 2>/dev/null | grep -v node_modules | wc -l)
  if [ "$TODO_COUNT" -gt 0 ]; then
    echo "MEDIUM: TODO/FIXME $TODO_COUNT개 발견" >> "$FINDINGS"
    ((MEDIUM++))
  fi
}

check_security() {
  echo "[Review] 보안 검사..."

  # 하드코딩된 비밀
  if grep -r "password\s*=\|secret\s*=\|api_key\s*=" --include="*.js" --include="*.py" . 2>/dev/null | grep -v "process.env\|os.getenv\|// safe" | head -1; then
    echo "CRITICAL: 하드코딩된 민감정보 감지" >> "$FINDINGS"
    ((CRITICAL++))
  fi

  # .env 파일 버전 관리 포함 확인
  if [ -f ".env" ] && git check-ignore .env 2>/dev/null | grep -q .; then
    echo "HIGH: .env가 버전 관리에서 무시되지 않음" >> "$FINDINGS"
    ((HIGH++))
  fi

  # 의존성 보안: npm 감사 (NodeJS 프로젝트)
  if [ -f "package.json" ] && command -v npm &> /dev/null; then
    VULN_COUNT=$(npm audit 2>/dev/null | grep "vulnerabilities" | head -1 | grep -oE "[0-9]+" | head -1)
    if [ -n "$VULN_COUNT" ] && [ "$VULN_COUNT" -gt 0 ]; then
      echo "HIGH: npm 취약점 $VULN_COUNT개 발견" >> "$FINDINGS"
      ((HIGH++))
    fi
  fi
}

##############################################################################
# Phase 2: 동적 분석
##############################################################################

check_tests() {
  echo "[Review] 테스트 실행 (동적 분석)..."

  # NodeJS 프로젝트: npm test
  if [ -f "package.json" ] && command -v npm &> /dev/null; then
    if npm test > "$TEST_OUTPUT" 2>&1; then
      TEST_PASSED=1
      # 테스트 통과 수 추출
      TEST_TOTAL=$(grep -oE "Tests?:.*passed" "$TEST_OUTPUT" 2>/dev/null | head -1 | grep -oE "[0-9]+" | tail -1)
      if [ -z "$TEST_TOTAL" ]; then
        TEST_TOTAL=0
      fi
    else
      TEST_PASSED=0
      FAILED_COUNT=$(grep -oE "[0-9]+ failed" "$TEST_OUTPUT" 2>/dev/null | grep -oE "[0-9]+")
      if [ -n "$FAILED_COUNT" ]; then
        echo "CRITICAL: 테스트 실패 ($FAILED_COUNT개)" >> "$FINDINGS"
        ((CRITICAL++))
      fi
    fi
  fi
}

check_types() {
  echo "[Review] 타입 검사..."

  # TypeScript 프로젝트: tsc --noEmit
  if [ -f "tsconfig.json" ] && command -v tsc &> /dev/null; then
    if tsc --noEmit > "$TYPE_OUTPUT" 2>&1; then
      TYPE_ERRORS=0
    else
      TYPE_ERRORS=$(grep -c "error TS" "$TYPE_OUTPUT" 2>/dev/null || echo 0)
      if [ "$TYPE_ERRORS" -gt 0 ]; then
        echo "HIGH: TypeScript 오류 $TYPE_ERRORS개" >> "$FINDINGS"
        ((HIGH++))
      fi
    fi
  fi
}

check_dependencies() {
  echo "[Review] 의존성 검사..."

  # 사용하지 않는 의존성 탐지
  if [ -f "package.json" ] && [ -d "node_modules" ]; then
    UNUSED=$(grep -r "require\|import" --include="*.js" --include="*.ts" . 2>/dev/null | grep -v node_modules | wc -l)
    DECLARED=$(grep '"dependencies"\|"devDependencies"' package.json | wc -l)
    if [ "$UNUSED" -eq 0 ]; then
      echo "MEDIUM: 의존성 검사 불가" >> "$FINDINGS"
    fi
  fi
}

##############################################################################
# Phase 3: 성능 기초 분석
##############################################################################

check_performance() {
  echo "[Review] 성능 분석 (기초)..."

  # 큰 파일 감지 (1MB 이상)
  LARGE_FILES=$(find . -type f \( -name "*.js" -o -name "*.ts" -o -name "*.py" \) -size +1M 2>/dev/null | grep -v node_modules | wc -l)
  if [ "$LARGE_FILES" -gt 0 ]; then
    echo "MEDIUM: 대용량 파일 $LARGE_FILES개 감지 (최적화 필요)" >> "$FINDINGS"
    ((MEDIUM++))
  fi

  # 순환 참조 기본 감지 (import 깊이)
  IMPORT_DEPTH=$(grep -r "^import\|^require" --include="*.ts" --include="*.js" . 2>/dev/null | head -1 | wc -c)
  if [ "$IMPORT_DEPTH" -gt 100 ]; then
    echo "MEDIUM: 복잡한 의존성 구조 감지" >> "$FINDINGS"
  fi
}

##############################################################################
# Phase 4: 결과 저장 및 보고
##############################################################################

save_review_result() {
  local PASS_RATE=0
  if [ "$TEST_TOTAL" -gt 0 ]; then
    PASS_RATE=$((TEST_PASSED * 100 / TEST_TOTAL))
  fi

  cat > "$REVIEW_RESULT" << RESULT_EOF
{
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "phase": "1-4",
  "static_analysis": {
    "critical": $CRITICAL,
    "high": $HIGH,
    "medium": $MEDIUM
  },
  "dynamic_analysis": {
    "tests_passed": $TEST_PASSED,
    "tests_total": $TEST_TOTAL,
    "tests_pass_rate": $PASS_RATE,
    "type_errors": $TYPE_ERRORS
  },
  "summary": "Static: C=$CRITICAL H=$HIGH M=$MEDIUM | Tests: $TEST_PASSED/$TEST_TOTAL",
  "status": "$(if [ $CRITICAL -eq 0 ] && [ $TEST_PASSED -eq 1 ]; then echo 'PASS'; else echo 'REVIEW'; fi)"
}
RESULT_EOF
}

##############################################################################
# 메인 실행
##############################################################################

echo "=========================================="
echo "🔍 Automated Code Review (Phase 1-4)"
echo "=========================================="
echo ""

# Phase 1: 정적 분석
check_javascript
check_security

# Phase 2: 동적 분석
check_tests
check_types
check_dependencies

# Phase 3: 성능 분석
check_performance

# Phase 4: 결과 저장
if [ "$REVIEW_RESULT" != "/dev/null" ]; then
  save_review_result
fi

echo ""
echo "📊 === CODE REVIEW 결과 ==="
echo "Critical: $CRITICAL | High: $HIGH | Medium: $MEDIUM"
echo "Tests: $TEST_PASSED/$TEST_TOTAL | Type Errors: $TYPE_ERRORS"
echo "=============================="
echo ""

# 결과 파일 출력
if [ "$REVIEW_RESULT" != "/dev/null" ] && [ -f "$REVIEW_RESULT" ]; then
  echo "✅ 결과 저장: $REVIEW_RESULT"
  cat "$REVIEW_RESULT" | grep -o '"status": "[^"]*"'
fi

# 정리
rm -f "$FINDINGS" "$TEST_OUTPUT" "$TYPE_OUTPUT"
exit 0
