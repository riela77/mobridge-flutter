import 'package:flutter/material.dart';
import 'package:sodam/pallete.dart';

class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  double baseFontSize = 16;
  String query = '';

  final List<_FAQItem> faqs = [
    _FAQItem(
      q: '얼굴 인식 로그인은 어떻게 하나요?',
      a: '''
1) 앱 최초 실행 > "얼굴 등록" 버튼 선택  
2) 화면 안내에 따라 얼굴을 정면/좌우로 천천히 돌려 캡처  
3) 다음부터는 앱 실행 시 자동 인식 → 로그인 완료  
- 인식이 잘 안되면 밝은 곳에서 안경/마스크를 잠시 벗고 시도해주세요.  
- 등록된 얼굴은 단말 내 보안 영역에 암호화 저장됩니다.''',
      tags: ['로그인', '얼굴인식', '보안'],
    ),
    _FAQItem(
      q: '비밀번호/얼굴인식이 실패해요.',
      a: '''
- 얼굴인식: 밝은 장소, 카메라 렌즈 닦기, 모자/마스크 제거 후 재시도  
- 여러 번 실패 시 "대체 로그인"을 눌러 아이디/비밀번호로 로그인  
- 여전히 안되면 설정 > 얼굴 재등록을 진행하세요.''',
      tags: ['로그인', '오류', '계정'],
    ),
    _FAQItem(
      q: '음성으로 병원 예약은 어떻게 해요?',
      a: '''
1) 하단 마이크 버튼을 길게 누르고 "내일 오전 10시에 내과 예약해줘"처럼 말씀하세요.  
2) Whisper가 음성을 글자로 변환 → LLM이 의도/시간/장소를 이해해 예약 절차를 안내합니다.  
3) 필요한 경우 확인 질문(이름/생년월일/선호 시간)을 드리고, 예약 완료 알림을 보냅니다.''',
      tags: ['예약', '음성', '병원'],
    ),
    _FAQItem(
      q: '배편(선박) 예약 확인은 어디서 하나요?',
      a: '''
- 홈 > "예약하기" 또는 "예약 확인" 아이콘 > 캘린더에서 날짜 선택  
- 해당 날짜의 예약 내역(출발/도착, 선박명, 탑승시간, 연계 교통)이 표시됩니다.  
- 변경/취소는 상세 보기 화면의 버튼을 이용하세요.''',
      tags: ['배편', '선박', '예약확인', '캘린더'],
    ),
    _FAQItem(
      q: '노선(경로)은 어떻게 최적화되나요?',
      a: '''
- 강화학습 기반 경로 최적화로 수요(탑승 요청)와 실시간 운행 상황을 반영합니다.  
- 정류장 추천, 경유지 순서, 환승 연결까지 자동 계산해 이동 시간을 줄입니다.  
- 네트워크 장애 시 최근에 계산한 안전 노선으로 대체 운행합니다.''',
      tags: ['노선', '경로', '최적화', 'DRT'],
    ),
    _FAQItem(
      q: '데이터/개인정보는 안전한가요?',
      a: '''
- 음성/개인정보는 전송/저장 시 암호화됩니다.  
- 민감 정보는 최소한으로 처리하며, 이용 목적 외 보관하지 않습니다.  
- 설정 > 개인정보 메뉴에서 보관 기간과 삭제를 직접 관리할 수 있습니다.''',
      tags: ['보안', '개인정보', '프라이버시'],
    ),
    _FAQItem(
      q: '앱 글자가 작아요. 더 크게 볼 수 있나요?',
      a: '''
- 본 화면 하단의 글자 크기 조절 슬라이더를 사용하세요.  
- 시스템 접근성(폰 설정)의 글꼴 크기/굵기도 지원합니다.''',
      tags: ['접근성', '글꼴', '가시성'],
    ),
    _FAQItem(
      q: '오프라인(데이터 없음)에서도 쓸 수 있나요?',
      a: '''
- 기본 예약 내역, 최근 노선, 오프라인 안내는 제한적으로 표시됩니다.  
- 음성 인식/경로 재계산은 네트워크 연결 시 더 정확하게 동작합니다.''',
      tags: ['오프라인', '네트워크'],
    ),
    _FAQItem(
      q: '가족(보호자)에게도 알림이 가나요?',
      a: '''
- 보호자 연결을 설정하면 예약/탑승/하선 등의 상황 알림을 보호자에게도 발송합니다.  
- 설정 > 보호자 관리에서 수신 범위와 시간을 조절하세요.''',
      tags: ['보호자', '알림', '공유'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final themeColor = Pallete.mainBlue;

    final filtered = faqs.where((f) {
      if (query.trim().isEmpty) return true;
      final qLower = query.toLowerCase();
      return f.q.toLowerCase().contains(qLower) ||
          f.a.toLowerCase().contains(qLower) ||
          f.tags.any((t) => t.toLowerCase().contains(qLower));
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('사용 방법 & 자주 묻는 질문'),
        centerTitle: true,
        backgroundColor: themeColor,
      ),
      body: Column(
        children: [
          // 상단 요약 카드(빠른 시작)
          _QuickStartStrip(baseFontSize: baseFontSize, themeColor: themeColor),

          // 검색창
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => query = v),
              style: TextStyle(fontSize: baseFontSize),
              decoration: InputDecoration(
                hintText: '검색: 예) 얼굴인식, 배편, 예약, 노선…',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.black.withOpacity(0.035),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ),

          // FAQ 리스트
          Expanded(
            child: filtered.isEmpty
                ? Center(
              child: Text(
                '결과가 없어요. 다른 키워드로 검색해보세요.',
                style: TextStyle(fontSize: baseFontSize * 0.95, color: Colors.grey[700]),
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              itemCount: filtered.length,
              itemBuilder: (context, i) {
                final item = filtered[i];
                return Card(
                  elevation: 1.5,
                  shadowColor: Colors.black12,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      dividerColor: Colors.transparent,
                    ),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      title: Text(
                        item.q,
                        style: TextStyle(
                          fontSize: baseFontSize + 1,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF2E3440),
                        ),
                      ),
                      subtitle: item.tags.isEmpty
                          ? null
                          : Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: item.tags
                              .map((t) => _TagChip(text: t, color: themeColor))
                              .toList(),
                        ),
                      ),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            item.a,
                            style: TextStyle(
                              fontSize: baseFontSize,
                              height: 1.45,
                              color: const Color(0xFF3B4252),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // 하단: 글자 크기 / 피드백
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                )
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.text_fields, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Slider(
                        value: baseFontSize,
                        min: 14,
                        max: 22,
                        divisions: 8,
                        label: '${baseFontSize.toStringAsFixed(0)}',
                        onChanged: (v) => setState(() => baseFontSize = v),
                        activeColor: themeColor,
                        inactiveColor: themeColor.withOpacity(0.3),
                      ),
                    ),
                    Text('글자 크기', style: TextStyle(fontSize: baseFontSize * 0.9)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('도움말이 클립보드로 복사되었습니다.')),
                          );
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('도움말 복사'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: themeColor,
                          side: BorderSide(color: themeColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('피드백 감사합니다! 곧 반영하겠습니다.')),
                          );
                        },
                        icon: const Icon(Icons.feedback),
                        label: const Text('피드백 보내기'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: themeColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStartStrip extends StatelessWidget {
  final double baseFontSize;
  final Color themeColor;
  const _QuickStartStrip({required this.baseFontSize, required this.themeColor});

  @override
  Widget build(BuildContext context) {
    final items = [
      _QuickCardData(
        icon: Icons.face_retouching_natural,
        title: '얼굴인식 로그인',
        desc: '첫 등록 후엔 자동 로그인',
      ),
      _QuickCardData(
        icon: Icons.mic,
        title: '음성으로 예약',
        desc: '“내일 10시 내과 예약”',
      ),
      _QuickCardData(
        icon: Icons.directions_boat_filled,
        title: '배편 확인',
        desc: '캘린더에서 날짜 선택',
      ),
      _QuickCardData(
        icon: Icons.route,
        title: '최적 노선',
        desc: 'AI 경로 자동 안내',
      ),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 0, 8),
      height: 118,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final c = items[i];
          return Container(
            width: 200,
            decoration: BoxDecoration(
              color: themeColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: themeColor.withOpacity(0.2)),
            ),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: themeColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(c.icon, color: themeColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.title,
                        style: TextStyle(
                          fontSize: baseFontSize,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2E3440),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        c.desc,
                        style: TextStyle(
                          fontSize: baseFontSize - 2,
                          color: const Color(0xFF4C566A),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String text;
  final Color color;
  const _TagChip({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          color: color,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
      ),
    );
  }
}

class _FAQItem {
  final String q;
  final String a;
  final List<String> tags;
  _FAQItem({required this.q, required this.a, this.tags = const []});
}

class _QuickCardData {
  final IconData icon;
  final String title;
  final String desc;
  _QuickCardData({required this.icon, required this.title, required this.desc});
}
