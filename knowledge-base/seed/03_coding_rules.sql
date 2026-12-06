-- 간단수정 작업 규칙 (16개) — 메타데이터 + 가져온 콘텐츠
INSERT OR REPLACE INTO coding_rules (id, rule_id, category, file_patterns, content, notion_url) VALUES
('3d0a73e34f048145a6f5dfbd483f872c', 'RULE-UI-001', '화면/UI', '["JSP"]',
 '핵심: 폼 테이블 colspan/rowspan 수정 시, 요청받은 변경 외의 값은 절대 임의 조정 금지.
체크리스트:
- 수정 대상 행의 colspan/rowspan만 변경했는가?
- 다른 행의 colspan/rowspan 기존 값을 유지했는가?
- 수정 후 전체 테이블 정렬이 깨지지 않았는지 diff로 확인했는가?
- 정렬이 깨질 수밖에 없는 경우, 어떤 셀을 바꿔야 하는지 설명하고 확인받았는가?
위반 예시: [th:자격구분 colspan=1][td colspan=3][th:권한 colspan=1][td colspan=3] 합계=8 → 임의로 colspan=2로 줄이면 합계=6으로 깨짐',
 'https://app.notion.com/p/3d0a73e34f048145a6f5dfbd483f872c'),
('3d1a73e34f0481d49816df4e4cedbbfb', 'RULE-UI-002', '화면/UI', '["JSP"]', NULL, 'https://app.notion.com/p/3d1a73e34f0481d49816df4e4cedbbfb'),
('3d1a73e34f0481a1801be1496edf0600', 'RULE-UI-003', '화면/UI', '["JSP"]', NULL, 'https://app.notion.com/p/3d1a73e34f0481a1801be1496edf0600'),
('3d1a73e34f0481eeac8ac3215d7c84d1', 'RULE-JS-001', 'JS검증로직', '["JSP","Controller"]', NULL, 'https://app.notion.com/p/3d1a73e34f0481eeac8ac3215d7c84d1'),
('3d1a73e34f0481f08483dc1e657d4df1', 'RULE-JS-002', 'JS검증로직', '["JSP","Mapper XML"]', NULL, 'https://app.notion.com/p/3d1a73e34f0481f08483dc1e657d4df1'),
('3d1a73e34f048140a74ad17ddcecfbb7', 'RULE-BIZ-001', '비즈니스로직', '["Controller","Service","DAO"]', NULL, 'https://app.notion.com/p/3d1a73e34f048140a74ad17ddcecfbb7'),
('3d1a73e34f0481f2be0dff5f0f7f5162', 'RULE-BIZ-002', '비즈니스로직', '["Controller","Service"]', NULL, 'https://app.notion.com/p/3d1a73e34f0481f2be0dff5f0f7f5162'),
('3d1a73e34f0481c39834f70f0c2ba1ab', 'RULE-SQL-001', 'Mapper/쿼리', '["Mapper XML"]', NULL, 'https://app.notion.com/p/3d1a73e34f0481c39834f70f0c2ba1ab'),
('3d1a73e34f048132a1c0fb781cd44258', 'RULE-SQL-002', 'Mapper/쿼리', '["Mapper XML"]', NULL, 'https://app.notion.com/p/3d1a73e34f048132a1c0fb781cd44258'),
('3d0a73e34f0481388089d2d3c428ad55', 'RULE-COM-001', '공통', '["전체"]', NULL, 'https://app.notion.com/p/3d0a73e34f0481388089d2d3c428ad55'),
('3d0a73e34f0481259303c2ebeecc3ac4', 'RULE-COM-002', '공통', '["전체"]', NULL, 'https://app.notion.com/p/3d0a73e34f0481259303c2ebeecc3ac4'),
('3d1a73e34f0481eaaacce308fab7bbb3', 'RULE-COM-003', '공통', '["VO","Mapper XML"]', NULL, 'https://app.notion.com/p/3d1a73e34f0481eaaacce308fab7bbb3'),
('3d1a73e34f0481feb5ead250ab911062', 'RULE-COM-004', '공통', '["전체"]', NULL, 'https://app.notion.com/p/3d1a73e34f0481feb5ead250ab911062'),
('3d1a73e34f0481a2abd1c9dcedb2fa8b', 'RULE-COM-005', '공통', '["전체"]', NULL, 'https://app.notion.com/p/3d1a73e34f0481a2abd1c9dcedb2fa8b'),
('3d1a73e34f0481e1ab0cc4390e51d3f5', 'RULE-COM-006', '공통', '["전체"]', NULL, 'https://app.notion.com/p/3d1a73e34f0481e1ab0cc4390e51d3f5'),
('3d1a73e34f0481e8bbaaf488d25e5285', 'RULE-COM-007', '공통', '["Mapper XML","Java 전체"]', NULL, 'https://app.notion.com/p/3d1a73e34f0481e8bbaaf488d25e5285');

-- FTS 인덱스
INSERT OR REPLACE INTO kb_fts (title, tags, content, source_table, source_id, notion_url)
SELECT rule_id,
       COALESCE(category,'') || ' ' || COALESCE(file_patterns,''),
       COALESCE(content,''),
       'coding_rules', id, notion_url
FROM coding_rules;
