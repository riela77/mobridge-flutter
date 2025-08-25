import 'package:flutter/material.dart';

class MainPageButton extends StatelessWidget {
  final Widget destination;
  final String text;
  final Color backColor;
  final String iconPath;

  const MainPageButton({
    super.key,
    required this.destination,
    required this.text,
    required this.backColor,
    required this.iconPath,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: backColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        padding: const EdgeInsets.all(20),
      ),
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => destination),
        );
      },
      child: Column(
        children: [
          Image.asset(
            iconPath,
            width: 50,
            height: 50,
          ),
          const SizedBox(height: 10),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
