import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

class ReservationCalendarScreen extends StatefulWidget {
  const ReservationCalendarScreen({Key? key}) : super(key: key);

  @override
  State<ReservationCalendarScreen> createState() => _ReservationCalendarScreenState();
}

class _ReservationCalendarScreenState extends State<ReservationCalendarScreen> {
  DateTime focusedDay = DateTime.now();
  DateTime? selectedDay;

  // ✅ 예약 날짜와 내역 예시 데이터
  final Map<DateTime, String> reservations = {
    DateTime.utc(2025, 8, 12): "탑승지: 인천역\n경유지 1: 카페 신시모도\n도착지: 장봉도", // 저번주
    DateTime.utc(2025, 8, 19): "탑승지: 서울역\n경유지 1: 영종도 선착장\n도착지: 신도", // 이번주
    DateTime.utc(2025, 8, 27): "탑승지: 강화도\n경유지 1: 교동도 카페\n도착지: 석모도", // 다음주
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("DRT 예약 달력"),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ✅ 안내문
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.blue.shade50,
              child: const Text(
                "예약 일자를 선택하시면 \n예약 정보를 확인하실 수 있어요",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 10),
            TableCalendar(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: focusedDay,
              selectedDayPredicate: (day) => isSameDay(selectedDay, day),
              onDaySelected: (selected, focused) {
                setState(() {
                  selectedDay = selected;
                  focusedDay = focused;
                });

                // ✅ 예약 내역 있는 날짜면 팝업 띄우기
                DateTime normalized = DateTime.utc(selected.year, selected.month, selected.day);
                if (reservations.containsKey(normalized)) {
                  showDialog(
                    context: context,
                    builder: (context) {
                      return Dialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          height: MediaQuery.of(context).size.height * 0.4,
                          width: MediaQuery.of(context).size.width * 0.8,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "예약 내역",
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                              ),
                              const Divider(),
                              const SizedBox(height: 15),
                              Text(
                                reservations[normalized]!,
                                style: const TextStyle(fontSize: 18),
                              ),
                              const Spacer(),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }
              },
              calendarStyle: CalendarStyle(
                todayDecoration: const BoxDecoration(
                  color: Colors.blueAccent,
                  shape: BoxShape.circle,
                ),
                selectedDecoration: const BoxDecoration(
                  color: Colors.deepOrange,
                  shape: BoxShape.circle,
                ),
                // ✅ 예약된 날짜 꾸미기
                markerDecoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
              eventLoader: (day) {
                DateTime normalized = DateTime.utc(day.year, day.month, day.day);
                if (reservations.containsKey(normalized)) {
                  return [reservations[normalized]!];
                }
                return [];
              },
            ),
          ],
        ),
      ),
    );
  }
}
