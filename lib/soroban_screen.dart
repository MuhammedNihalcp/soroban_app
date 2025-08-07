import 'package:flutter/material.dart';

class SorobanPage extends StatefulWidget {
  const SorobanPage({super.key});

  @override
  State<SorobanPage> createState() => _SorobanPageState();
}

class _SorobanPageState extends State<SorobanPage> {
  final int rodCount = 5; // You can increase this (e.g., 9 for full digits)
  List<int> rodValues = [];
  final List<GlobalKey<_SorobanRodState>> rodKeys = [];

  @override
  void initState() {
    super.initState();
    rodValues = List.filled(rodCount, 0);
    rodKeys.addAll(
      List.generate(rodCount, (_) => GlobalKey<_SorobanRodState>()),
    );
  }

  void updateRodValue(int index, int value) {
    setState(() {
      rodValues[index] = value;
    });
  }

  void resetAllBeads() {
    for (var key in rodKeys) {
      key.currentState?.resetRod();
    }
    setState(() {
      rodValues = List.filled(rodCount, 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    int total = 0;
    for (var value in rodValues) {
      total = total * 10 + value;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Soroban Calculator'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: resetAllBeads,
            tooltip: "Reset Beads",
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(height: 20),
          Text(
            'Value: $total',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 20),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(rodCount, (index) {
                return SorobanRod(
                  key: rodKeys[index],
                  onValueChanged: (value) => updateRodValue(index, value),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class SorobanRod extends StatefulWidget {
  final Function(int value) onValueChanged;

  const SorobanRod({super.key, required this.onValueChanged});

  @override
  State<SorobanRod> createState() => _SorobanRodState();
}

class _SorobanRodState extends State<SorobanRod> {
  double heavenBeadY = -100;
  List<double> earthBeadsY = [140, 180, 220, 260];
  List<bool> earthLatched = [false, false, false, false];
  bool heavenLatched = false;

  final double snapThreshold = 20;
  final double heavenSnapY = -65;
  final double heavenRestY = -100;
  final List<double> earthSnapY = [100, 140, 180, 220];
  final List<double> earthRestY = [140, 180, 220, 260];

  void calculateRodValue() {
    int value = 0;
    if (heavenLatched) value += 5;
    for (bool latched in earthLatched) {
      if (latched) value += 1;
    }
    widget.onValueChanged(value);
  }

  void _onHeavenPanUpdate(DragUpdateDetails details) {
    setState(() {
      heavenBeadY += details.delta.dy;
    });
  }

  void _onHeavenPanEnd(DragEndDetails details) {
    setState(() {
      if (heavenBeadY > heavenRestY + snapThreshold) {
        heavenBeadY = heavenSnapY;
        heavenLatched = true;
      } else {
        heavenBeadY = heavenRestY;
        heavenLatched = false;
      }
      calculateRodValue();
    });
  }

  void _onEarthPanUpdate(int index, DragUpdateDetails details) {
    if (index > 0 &&
        (earthBeadsY[index - 1] < earthRestY[index - 1]) &&
        !earthLatched[index]) {
      setState(() {
        earthBeadsY[index] += details.delta.dy;
      });
    } else if (index == 0 && !earthLatched[index]) {
      setState(() {
        earthBeadsY[index] += details.delta.dy;
      });
    } else if (index < earthBeadsY.length &&
        earthLatched[index] &&
        index != earthBeadsY.length - 1 &&
        (earthBeadsY[index + 1] == earthRestY[index + 1])) {
      setState(() {
        earthBeadsY[index] += details.delta.dy;
      });
    } else if (index == earthBeadsY.length - 1 && earthLatched[index]) {
      setState(() {
        earthBeadsY[index] += details.delta.dy;
      });
    }
  }

  void _onEarthPanEnd(int index, DragEndDetails details) {
    setState(() {
      double currentY = earthBeadsY[index];
      double restY = earthRestY[index];

      if (currentY < restY - snapThreshold) {
        // If moved upward enough, latch just below the divider
        earthBeadsY[index] = earthSnapY[index];
        earthLatched[index] = true;
      } else {
        // Reset to resting position
        earthBeadsY[index] = restY;
        earthLatched[index] = false;
      }

      calculateRodValue();
    });
  }

  // 🧼 Reset rod to default position
  void resetRod() {
    setState(() {
      heavenBeadY = heavenRestY;
      heavenLatched = false;

      for (int i = 0; i < 4; i++) {
        earthBeadsY[i] = earthRestY[i];
        earthLatched[i] = false;
      }

      widget.onValueChanged(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 300,
      margin: EdgeInsets.symmetric(horizontal: 6),
      color: Colors.brown[100],
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Heaven bead
          AnimatedPositioned(
            duration: Duration(milliseconds: 200),
            top: heavenBeadY + 120,
            child: GestureDetector(
              onPanUpdate: _onHeavenPanUpdate,
              onPanEnd: _onHeavenPanEnd,
              child: _buildBead(Colors.red),
            ),
          ),

          // Divider bar
          Positioned(
            top: 90,
            child: Container(width: 60, height: 4, color: Colors.black),
          ),

          // Earth beads
          for (int i = 0; i < 4; i++)
            AnimatedPositioned(
              duration: Duration(milliseconds: 200),
              top: earthBeadsY[i],
              child: GestureDetector(
                onPanUpdate: (details) => _onEarthPanUpdate(i, details),
                onPanEnd: (details) => _onEarthPanEnd(i, details),
                child: _buildBead(Colors.green),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBead(Color color) {
    return Container(
      width: 50,
      height: 30,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 3)],
      ),
    );
  }
}
