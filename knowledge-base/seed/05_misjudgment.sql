-- 처리 오판단 이력 (2개)
INSERT OR REPLACE INTO misjudgment_history (id, name, cause, category, situation, should_have_checked, recurred, notion_url) VALUES
('3d0a73e34f04816ca59cc0ab875a2c73',
 '인사정보 등록 화면 비고 필드 추가 시 테이블 정렬 깨짐',
 '검증누락', '화면/UI',
 '인사정보 등록 화면(JSP)에 ''비고'' 필드를 추가하는 작업 중, 요청받지 않은 다른 행(자격구분/권한)의 colspan/rowspan 값을 임의로 조정하여 테이블 정렬이 깨짐.',
 '변경 대상 행 외의 colspan/rowspan은 기존 값을 유지해야 함. 수정 후 전체 테이블 정렬이 깨지지 않았는지 diff로 검증 필요.',
 0, 'https://app.notion.com/p/3d0a73e34f04816ca59cc0ab875a2c73'),
('3d0a73e34f048191ae13f68172f6be59',
 '메소드 파라미터 예시값(ERR) 맹신으로 오동작',
 '사용자예시값맹신', '공통',
 '사용자가 설명 중 예시로 던진 파라미터 값 ''ERR''을 그대로 코드에 사용. 실제 코드베이스에서는 ''ERROR''가 유효한 값이었으며, 교차검증 없이 예시값을 그대로 사용해 오동작 발생.',
 '사용자가 제시한 예시 값을 코드에 사용하기 전에, 실제 enum/상수 정의처와 기존 호출부를 grep으로 검색해 정확한 값을 확인해야 함.',
 0, 'https://app.notion.com/p/3d0a73e34f048191ae13f68172f6be59');

-- FTS 인덱스
INSERT OR REPLACE INTO kb_fts (title, tags, content, source_table, source_id, notion_url)
SELECT name,
       COALESCE(cause,'') || ' ' || COALESCE(category,''),
       COALESCE(situation,'') || ' ' || COALESCE(should_have_checked,''),
       'misjudgment_history', id, notion_url
FROM misjudgment_history;
