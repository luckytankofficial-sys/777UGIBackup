import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "../theme/theme.dart";

class LiveRefreshButton extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final String tooltip;
  final Color? color;
  final double size;
  final String? successMessage;

  const LiveRefreshButton({
    super.key,
    required this.onRefresh,
    this.tooltip = "Refresh",
    this.color,
    this.size = 22,
    this.successMessage,
  });

  @override
  State<LiveRefreshButton> createState() => _LiveRefreshButtonState();
}

class _LiveRefreshButtonState extends State<LiveRefreshButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    HapticFeedback.lightImpact();
    _controller.repeat();

    try {
      await widget.onRefresh();
      if (mounted && widget.successMessage != null && widget.successMessage!.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.black, size: 18),
                const SizedBox(width: 8),
                Text(
                  widget.successMessage!,
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
            backgroundColor: AppTheme.primaryColor,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) {
        _controller.stop();
        _controller.reset();
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: widget.tooltip,
      onPressed: _isRefreshing ? null : _handleRefresh,
      icon: RotationTransition(
        turns: _controller,
        child: Icon(
          Icons.refresh_rounded,
          color: widget.color ?? AppTheme.primaryColor,
          size: widget.size,
        ),
      ),
    );
  }
}
