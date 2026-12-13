-- CMS 수수료 프로세스 지식베이스 (12개)
INSERT OR REPLACE INTO cms_process (id, name, category, sub_category, doc_type, system, content, notion_url) VALUES
('3d0a73e34f04812e85efe52644025323', '수수료 설정 8가지 항목 상세', '수수료설정', '["비즈니스규칙","사전업무"]', '가이드', 'CMS',
 '수수료 설정 8가지 항목:
1. 계약상태 설정 — 보험사별 계약상태를 공통 코드로 표준화. CONT_STATUS → PRC_CONT_STATUS, PRC_NAPCNT
2. 납입방법 설정 — 보험사별 납입방법을 표준 코드로 변환. 출력: PRC_NAPMETHOD
3. 지급로직 설정 — 보험사+처리회차+처리계약상태+처리납입방법 조합으로 JIGUB_LOGIC_CD 결정. 미설정 조합 = NULL = 수수료 계산에서 자동 제외(주의!)
4. 수수료 마스터 — 수입 원장 → 건별 데이터 변환 시 계산 방식 정의(순서 기반 순차 계산)
5. 명세서 마스터 — 수입수수료 명세서 항목 구조 정의(대분류 → 소분류)
6. 수입수수료 표준데이터 명세 — 표준데이터 기반 명세서 표시(UNPIVOT 방식)
7. 표준데이터 생성 설정 — 표준데이터 각 항목의 계산 방식 정의(GROUP BY + 집계함수)
8. 지급규정 관리 — 회원사별 커스텀 수수료 로직(표준화 없음, 유연 설정)
핵심 비즈니스 규칙:
- 지급로직 설정 누락 = 수수료 계산 제외(JIGUB_LOGIC_CD → NULL)
- 사용인코드 미등록 = 모집자 사번 NULL → 수수료 전체 불가
- 마감 상태 CLS에서는 데이터 변경 불가
- ERP 연동은 삭제 후 재입력 방식
- 신규입사자는 별도 [신규입사자 적용] 필요',
 'https://app.notion.com/p/3d0a73e34f04812e85efe52644025323'),
('3d0a73e34f04816aae20cb819b259e5c', '오버라이드 지급수수료 - 차감방식 계산', '오버라이드', '["OVR마스터","프로시저","비즈니스규칙"]', '프로세스', 'CMS', NULL, 'https://app.notion.com/p/3d0a73e34f04816aae20cb819b259e5c'),
('3d0a73e34f0481b888c0c705ec7c7b2a', '지급유형 3가지 - 환산형/비례형/혼합형', '지급수수료', '["비즈니스규칙","FC지급표준"]', '비즈니스규칙', 'CMS', NULL, 'https://app.notion.com/p/3d0a73e34f0481b888c0c705ec7c7b2a'),
('3d0a73e34f04811caa53c6d3d2b068b6', '수수료 사전업무 - 조직/인사/계약 마감 프로세스', '수수료설정', '["사전업무","조직마감","인사마감","계약마감"]', '프로세스', 'CMS/ERP', NULL, 'https://app.notion.com/p/3d0a73e34f04811caa53c6d3d2b068b6'),
('3d0a73e34f0481269d80f48f22af1fea', '수입수수료 계산 - 엑셀업로드 → 건별 → 표준데이터', '수입수수료', '["엑셀업로드","수수료건별","표준데이터","프로시저"]', '프로세스', 'CMS', NULL, 'https://app.notion.com/p/3d0a73e34f0481269d80f48f22af1fea'),
('3d0a73e34f04814fa854dcd38c39e32f', '수수료 설정 - 계약상태/납입방법/표준데이터 설정', '수수료설정', '["비즈니스규칙","수수료건별","표준데이터"]', '프로세스', 'CMS', NULL, 'https://app.notion.com/p/3d0a73e34f04814fa854dcd38c39e32f'),
('3d0a73e34f0481678d11ee3c2e911210', '수수료 총합계(TOTAL_AMT) 구성 항목', '수입수수료', '["비즈니스규칙"]', '비즈니스규칙', 'CMS', NULL, 'https://app.notion.com/p/3d0a73e34f0481678d11ee3c2e911210'),
('3d0a73e34f04817bbfd3ffc95cea9f5b', 'GA 업무 핵심 용어 정리', '용어/개념', '["용어정의"]', '용어집', 'CMS/ERP', NULL, 'https://app.notion.com/p/3d0a73e34f04817bbfd3ffc95cea9f5b'),
('3d0a73e34f04818d90bceb3bcbeda3e3', '평가 프로세스 - 건별/인별/조직별 평가', '평가', '["건별평가","인별평가","조직별평가","프로시저"]', '프로세스', 'CMS', NULL, 'https://app.notion.com/p/3d0a73e34f04818d90bceb3bcbeda3e3'),
('3d0a73e34f0481aba60ce89d75581e18', '지급수수료 계산 프로세스', '지급수수료', '["FC지급표준","증권번호별","프로시저"]', '프로세스', 'CMS', NULL, 'https://app.notion.com/p/3d0a73e34f0481aba60ce89d75581e18'),
('3d0a73e34f0481b6aa98e445935ea136', '신계약매칭 & 감액/승환 처리', '수입수수료', '["신계약매칭","감액승환","프로시저"]', '프로세스', 'CMS', NULL, 'https://app.notion.com/p/3d0a73e34f0481b6aa98e445935ea136'),
('3d0a73e34f0481faa524c3176a847083', 'FC 계약마스터 & 오버라이드 마스터 생성', '계약마스터', '["FC마스터","OVR마스터","프로시저"]', '프로세스', 'CMS', NULL, 'https://app.notion.com/p/3d0a73e34f0481faa524c3176a847083');

-- FTS 인덱스
INSERT OR REPLACE INTO kb_fts (title, tags, content, source_table, source_id, notion_url)
SELECT name,
       COALESCE(category,'') || ' ' || COALESCE(sub_category,'') || ' ' || COALESCE(doc_type,'') || ' ' || COALESCE(system,''),
       COALESCE(content,''),
       'cms_process', id, notion_url
FROM cms_process;
