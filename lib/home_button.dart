import 'package:flutter/material.dart';

class DraggableHomeButton extends StatefulWidget {
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final Offset initialPosition;

  const DraggableHomeButton({
    super.key,
    required this.onTap,
    this.size = 45,
    this.iconSize = 25,
    this.initialPosition = const Offset(33, 18),
  });

  @override
  State<DraggableHomeButton> createState() => _DraggableHomeButtonState();
}

class _DraggableHomeButtonState extends State<DraggableHomeButton> {
  late Offset _position;

  @override
  void initState() {
    super.initState();
    _position = widget.initialPosition;
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: _position.dx,
      top: _position.dy,
      child: Draggable(
        feedback: Material(
          elevation: 0,
          borderRadius: BorderRadius.circular(25),
          color: Colors.transparent,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              gradient: LinearGradient(
                colors: [Color(0xFF8D8073), Color(0xFF6B5F52)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Icon(Icons.home, color: Colors.white, size: widget.iconSize),
          ),
        ),
        childWhenDragging: Opacity(
          opacity: 0.5,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(20),
            color: Color(0xFF8D8073),
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                gradient: LinearGradient(
                  colors: [Color(0xFF8D8073), Color(0xFF6B5F52)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Icon(
                Icons.home,
                color: Colors.white,
                size: widget.iconSize,
              ),
            ),
          ),
        ),
        onDragEnd: (details) {
          final screenSize = MediaQuery.of(context).size;

          double newX = details.offset.dx.clamp(
            0.0,
            screenSize.width - widget.size,
          );
          double newY = details.offset.dy.clamp(
            0.0,
            screenSize.height - widget.size,
          );

          setState(() {
            _position = Offset(newX, newY);
          });
        },
        child: GestureDetector(
          onTap: widget.onTap,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(20),
            color: Color(0xFF8D8073),
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                gradient: LinearGradient(
                  colors: [Color(0xFF8D8073), Color(0xFF6B5F52)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    offset: Offset(0, 4),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Icon(
                Icons.home,
                color: Colors.white,
                size: widget.iconSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
