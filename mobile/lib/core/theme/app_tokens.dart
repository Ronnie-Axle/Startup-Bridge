import 'package:flutter/material.dart';

/// Single source of truth for every design decision.
/// Import this file; never hard-code colours, spacing, or radii in widgets.
abstract final class AppTokens {
  // ── Brand colours ─────────────────────────────────────────────────────────
  static const Color brand        = Color(0xFF1E5ED6); // Cobalt / Royal Blue — primary CTA
  static const Color brandDark    = Color(0xFF1448A8); // Pressed / hover shade
  static const Color tintLight    = Color(0xFFEAF2FF); // Icon containers, selected chips
  static const Color tintMid      = Color(0xFFDCE9FF); // Subtle highlights

  // ── Canvas & surfaces ─────────────────────────────────────────────────────
  static const Color canvas       = Color(0xFFF4F6FA); // Page / scaffold background
  static const Color surface      = Color(0xFFFFFFFF); // Cards, inputs
  static const Color surfaceAlt   = Color(0xFFF0F4FF); // Alternate card tint

  // ── Text ──────────────────────────────────────────────────────────────────
  static const Color textPrimary  = Color(0xFF111827); // Headings, values
  static const Color textSecond   = Color(0xFF6B7280); // Subtitles, metadata
  static const Color textDisabled = Color(0xFFB0B7C3);

  // ── Borders & dividers ────────────────────────────────────────────────────
  static const Color border       = Color(0xFFE5E7EB);
  static const Color divider      = Color(0xFFE5E7EB);

  // ── Semantic status ───────────────────────────────────────────────────────
  // Compliant / Approved / Connected
  static const Color statusGreen      = Color(0xFF16A34A);
  static const Color statusGreenBg    = Color(0xFFDCFCE7);
  // Pending / In-Review
  static const Color statusAmber      = Color(0xFFD97706);
  static const Color statusAmberBg    = Color(0xFFFEF3C7);
  // Rejected / Action-Required / Error
  static const Color statusRed        = Color(0xFFDC2626);
  static const Color statusRedBg      = Color(0xFFFEE2E2);
  // Info / Processing
  static const Color statusBlue       = Color(0xFF1E5ED6);
  static const Color statusBlueBg     = Color(0xFFEAF2FF);

  // ── Celery job states (map to semantic palette) ────────────────────────────
  static const Color jobQueued     = statusAmber;
  static const Color jobProcessing = statusBlue;
  static const Color jobDone       = statusGreen;
  static const Color jobFailed     = statusRed;

  // ── Legacy aliases kept so existing badge/banner widgets compile ──────────
  static const Color statusCompliant      = statusGreen;
  static const Color statusInReview       = statusAmber;
  static const Color statusPending        = statusBlue;
  static const Color statusActionRequired = statusRed;
  static const Color statusNonCompliant   = statusRed;

  // ── Spacing ───────────────────────────────────────────────────────────────
  static const double sp4  = 4;
  static const double sp6  = 6;
  static const double sp8  = 8;
  static const double sp10 = 10;
  static const double sp12 = 12;
  static const double sp14 = 14;
  static const double sp16 = 16;
  static const double sp20 = 20;
  static const double sp24 = 24;
  static const double sp32 = 32;
  static const double sp40 = 40;
  static const double sp48 = 48;

  // ── Page padding helpers ──────────────────────────────────────────────────
  /// Horizontal page inset: wider on desktop, compact on mobile.
  static double pagePad(double width) => width >= desktopBreak ? sp32 : sp16;
  /// Max width of the centred content column on wide viewports.
  static const double contentMaxWidth = 860;

  // ── Border radius ─────────────────────────────────────────────────────────
  static const double r4  = 4;
  static const double r8  = 8;
  static const double r12 = 12;
  static const double r16 = 16;
  static const double r24 = 24;

  static final BorderRadius card   = BorderRadius.circular(r16);
  static final BorderRadius button = BorderRadius.circular(r12);
  static final BorderRadius chip   = BorderRadius.circular(r24);
  static final BorderRadius input  = BorderRadius.circular(r12);
  static final BorderRadius sm     = BorderRadius.circular(r8);

  // ── Responsive breakpoints ────────────────────────────────────────────────
  /// Below this: BottomNavigationBar + compact layout.
  static const double mobileBreak  = 600;
  /// Above this: centred content column.
  static const double desktopBreak = 900;

  // ── Elevation ─────────────────────────────────────────────────────────────
  static const double cardElevation    = 0;
  static const double surfaceElevation = 0;
}
