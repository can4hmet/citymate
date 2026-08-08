import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Single access point for icons — no emoji anywhere in the product
/// (CLAUDE.md §10). Wrapping [LucideIcons] behind this class means a future
/// icon-set swap (once final category/transit iconography is sourced,
/// increment 4/5) touches one file, not every call site.
///
/// Lucide gives every icon the same stroke weight and optical size, which
/// is the concrete mechanism satisfying the spec's icon consistency rule.
abstract final class AppIcons {
  const AppIcons._();
  // Showcase / design-system chrome.
  static const IconData palette = LucideIcons.palette;
  static const IconData typography = LucideIcons.type;
  static const IconData buttons = LucideIcons.mousePointerClick;
  static const IconData cards = LucideIcons.layoutGrid;
  static const IconData inputs = LucideIcons.squareStack;
  static const IconData loadingStates = LucideIcons.layers;
  static const IconData bottomSheets = LucideIcons.panelBottom;
  static const IconData icons = LucideIcons.sparkles;

  // Theme toggle.
  static const IconData themeDark = LucideIcons.moon;
  static const IconData themeLight = LucideIcons.sun;
  static const IconData themeSystem = LucideIcons.monitor;

  // Empty-state variants.
  static const IconData emptyGeneric = LucideIcons.inbox;
  static const IconData emptyError = LucideIcons.circleAlert;
  static const IconData emptyOffline = LucideIcons.wifiOff;
  static const IconData emptyNoResults = LucideIcons.eye;
  static const IconData emptyNoPermission = LucideIcons.listChecks;

  // Forms and identity.
  static const IconData reveal = LucideIcons.eye;
  static const IconData conceal = LucideIcons.eyeOff;
  static const IconData fieldValid = LucideIcons.circleCheck;
  static const IconData ruleUnmet = LucideIcons.circle;
  static const IconData mail = LucideIcons.mail;
  static const IconData person = LucideIcons.user;
  static const IconData business = LucideIcons.store;
  static const IconData signOut = LucideIcons.logOut;
  static const IconData back = LucideIcons.arrowLeft;
  static const IconData forward = LucideIcons.chevronRight;
  static const IconData shield = LucideIcons.shieldCheck;
  static const IconData externalLink = LucideIcons.externalLink;

  // Feedback / premium.
  static const IconData premiumLock = LucideIcons.lock;
  static const IconData payment = LucideIcons.creditCard;

  // Onboarding.
  static const IconData exploreCity = LucideIcons.mapPin;
  static const IconData transitRoute = LucideIcons.route;
  static const IconData offlineMode = LucideIcons.downloadCloud;
  static const IconData notification = LucideIcons.bell;
  static const IconData location = LucideIcons.locateFixed;
  static const IconData guest = LucideIcons.compass;
}
