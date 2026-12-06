-- AI 코드 수정 핵심 규칙 5가지 (절대 준수)
INSERT OR REPLACE INTO core_rules (step, title, description) VALUES
(1, '모호성 우선 확인',   '요청 대상(파일/메소드/필드)이 후보 2개 이상이면 임의 선택 금지 → 후보를 나열해 확인받을 것'),
(2, '예시값 교차검증',    '사용자가 예시로 던진 코드/파라미터 값은 "의도 힌트"일 뿐. 실제 코드베이스의 정의(enum, 상수, 메소드 시그니처)를 grep으로 검증 후 사용'),
(3, '기존 관례 확인',     '유사 화면/로직/쿼리가 프로젝트 내 있으면 그 패턴과 네이밍/구조를 먼저 참고하고 따를 것. 새 패턴 임의 생성 금지'),
(4, '검증 후 완료 보고',  '화면: diff로 기존 정렬 확인 / 로직·쿼리: 관련 호출부 grep 재확인. 검증 없이 "완료"라고 보고하지 말 것'),
(5, '오판단 기록',        '예시와 실제 값이 달랐거나 모호성 확인 질문을 던진 경우 → 처리 오판단 이력 DB에 1건 기록');

-- 수수료 처리 파이프라인
INSERT OR REPLACE INTO pipeline_mapping (procedure, stage, description) VALUES
('PRC_ST100', '수입', '수입수수료 엑셀 업로드 원천 데이터 → SU_SUIP_DATA_MONTH'),
('PRC_ST110', '수입', '수입수수료 명세서 금액 계산 → SU_SUIP_STAT_AMT_MONTH'),
('PRC_ST120', '수입', '수입수수료 건별 1차 정제 → SU_SUIP_AMT_MONTH'),
('PRC_ST130', '수입', '수입수수료 표준데이터 생성 → SU_SUIP_STANDARD_DATA_MONTH'),
('PRC_ST140', '수입', '신계약매칭 & 감액/승환 처리 → SU_SUIP_STANDARD_NEWCONT_MONTH, SU_SUIP_STANDARD_REDUCE_MONTH'),
('PRC_ST200', '평가', '건별 평가 → SU_CASE_EVALUATION_MONTH'),
('PRC_ST210', '평가', '인별 평가 → SU_EMP_EVALUATION_MONTH'),
('PRC_ST220', '평가', '조직별 평가 → SU_SCD_EVALUATION_MONTH'),
('PRC_ST300', '마스터', 'FC 계약마스터 생성 → SU_FC_CONTRACT_MST_MONTH'),
('PRC_ST310', '마스터', '오버라이드 계약마스터 생성 → SU_OVR_CONTRACT_MST_MONTH'),
('PRC_ST320', '마스터', 'FC 계산마스터(지급표준) 생성 → SU_FC_STANDARD_DATA_MONTH'),
('PRC_ST400', '지급', '지급수수료 초기화'),
('PRC_ST410', '지급', '지급수수료 계산 → SU_FC_JIGUB_PROCESS_MONTH'),
('PRC_ST420', '지급', '지급수수료 최종 집계');
