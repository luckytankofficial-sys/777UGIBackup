import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class CryptoLogo extends StatelessWidget {
  final String symbol;
  final double size;

  const CryptoLogo({
    super.key,
    required this.symbol,
    this.size = 28,
  });

  String? _getAssetPath() {
    switch (symbol.toUpperCase()) {
      case 'ETH':
      case 'ETHER':
      case 'ETHEREUM':
        return 'assets/logos/eth.png';
      case 'BNB':
      case 'BSC':
        return 'assets/logos/bnb.png';
      case 'TRX':
      case 'TRON':
        return 'assets/logos/trx.png';
      case 'SOL':
      case 'SOLANA':
        return 'assets/logos/sol.png';
      case 'USDT':
        return 'assets/logos/usdt_3d.png';
      case '777':
        return 'assets/logos/777logo.png';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final assetPath = _getAssetPath();

    if (assetPath != null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipOval(
          child: Image.asset(
            assetPath,
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => _buildFallback(),
          ),
        ),
      );
    }

    return _buildFallback();
  }

  Widget _buildFallback() {
    final s = symbol.toUpperCase();
    final text = s.isNotEmpty ? s.substring(0, s.length > 3 ? 3 : s.length) : '⬡';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            AppTheme.primary.withValues(alpha: 0.3),
            AppTheme.primaryBlue.withValues(alpha: 0.5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppTheme.primary.withValues(alpha: 0.6),
          width: 1.2,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.35,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
