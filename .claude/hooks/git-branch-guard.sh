#!/bin/bash
# Block git commit on dev/main branches

TOOL_INPUT=$(cat)
COMMAND=$(echo "$TOOL_INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('tool_input',{}).get('command',''))" 2>/dev/null)

# Only intercept git commit commands
if ! echo "$COMMAND" | grep -qE '^git commit|&& git commit'; then
  exit 0
fi

BRANCH=$(git -C "${CLAUDE_PROJECT_DIR}" branch --show-current 2>/dev/null)

if [[ "$BRANCH" == "dev" || "$BRANCH" == "main" ]]; then
  echo "🚫 git commit은 dev/main 브랜치에서 실행할 수 없습니다. (현재: $BRANCH)"
  echo "   feature 브랜치를 생성한 후 다시 시도하세요:"
  echo "   git checkout -b feature/<작업명>"
  exit 1
fi

exit 0
