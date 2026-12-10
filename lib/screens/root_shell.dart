import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets/glass.dart';
import 'home_screen.dart';
import 'tickets_screen.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final count = AppScope.of(context).bookings.length;
    return Scaffold(
      backgroundColor: AppColors.bg,
      extendBody: true,
      body: IndexedStack(index: _tab, children: const [HomeScreen(), TicketsScreen()]),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(60, 0, 60, 12),
        child: Glass(
          padding: const EdgeInsets.all(6),
          radius: 28,
          child: Row(
            children: [
              _item(0, Icons.music_note_rounded, 'Discover'),
              _item(1, Icons.confirmation_number_rounded, count > 0 ? 'Tickets ($count)' : 'Tickets'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int index, IconData icon, String label) {
    final active = _tab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _tab = index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: active ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(22)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: active ? Colors.black : AppColors.textDim),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: active ? Colors.black : AppColors.textDim)),
            ],
          ),
        ),
      ),
    );
  }
}
