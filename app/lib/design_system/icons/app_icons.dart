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
  static const IconData password = LucideIcons.lock;

  /// The curved handset, not the slab. A modern phone outline reads
  /// as "a phone" the object; the handset reads as "telephone" the
  /// method, which is what this label means next to Google and Apple.
  static const IconData phone = LucideIcons.phone;
  static const IconData proceed = LucideIcons.arrowRight;
  static const IconData link = LucideIcons.link;
  static const IconData externalLink = LucideIcons.externalLink;

  // Feedback / premium.
  static const IconData premiumLock = LucideIcons.lock;
  static const IconData payment = LucideIcons.creditCard;

  // Business categories. One glyph per category, used on the map pin
  // itself as well as in filter chips — a pin has to say *what* it is
  // before it is tapped, and colour alone cannot carry six meanings.
  static const IconData categoryPharmacy = LucideIcons.pill;
  static const IconData categoryCafe = LucideIcons.coffee;
  static const IconData categoryRestaurant = LucideIcons.utensils;
  static const IconData categoryMarket = LucideIcons.shoppingBasket;
  static const IconData categoryHospital = LucideIcons.stethoscope;
  static const IconData categoryBarber = LucideIcons.scissors;

  // Transit modes.
  static const IconData transitMetro = LucideIcons.trainFront;
  static const IconData transitTram = LucideIcons.tramFront;
  static const IconData transitBus = LucideIcons.bus;
  static const IconData transitMinibus = LucideIcons.carFront;
  static const IconData transitSea = LucideIcons.ship;

  // City picking.
  static const IconData search = LucideIcons.search;
  static const IconData clearSearch = LucideIcons.x;

  /// The two ways of reading the same 81 provinces. Both are first-class:
  /// §4 requires the list to be a full alternative to the map, not a
  /// fallback, because a map is unusable with a screen reader.
  static const IconData viewMap = LucideIcons.map;
  static const IconData viewList = LucideIcons.list;

  /// Leaves the city screen for the picker.
  ///
  /// A map with a pin on it, not an abstract swap/repeat glyph: it draws
  /// the destination itself, so what it does reads before the label under
  /// it does. See `docs/sehir-haritasi-tasarim.md`.
  static const IconData changeCity = LucideIcons.mapPinned;

  /// A province the app has not opened yet.
  static const IconData comingSoon = LucideIcons.clock;

  // Onboarding.
  static const IconData exploreCity = LucideIcons.mapPin;
  static const IconData transitRoute = LucideIcons.route;
  static const IconData offlineMode = LucideIcons.downloadCloud;
  static const IconData notification = LucideIcons.bell;
  static const IconData location = LucideIcons.locateFixed;
  static const IconData guest = LucideIcons.compass;

  /// Pusula, the assistant.
  ///
  /// **The same glyph as [guest], on purpose.** A compass is the product's
  /// own metaphor — orientation rather than turn-by-turn — and the
  /// assistant is named after it. The two never share a screen, and a
  /// sparkle or a wand here would say "there is a language model in this
  /// app", which is not the promise: the promise is that it knows *this
  /// city*.
  static const IconData assistant = LucideIcons.compass;

  // ── Settings ──────────────────────────────────────────────────────────
  // One family, one weight, one optical size (§10): everything below is
  // Lucide, like every other glyph in the product.
  static const IconData atSign = LucideIcons.atSign;
  static const IconData more = LucideIcons.ellipsis;
  static const IconData previous = LucideIcons.chevronLeft;
  static const IconData globe = LucideIcons.globe;
  static const IconData disk = LucideIcons.hardDrive;
  static const IconData moonStar = LucideIcons.moonStar;
  static const IconData standing = LucideIcons.personStanding;
  static const IconData copy = LucideIcons.copy;
  static const IconData settings = LucideIcons.settings;
  static const IconData appearance = LucideIcons.paintbrush;
  static const IconData privacy = LucideIcons.shieldCheck;
  static const IconData language = LucideIcons.languages;
  static const IconData accessibility = LucideIcons.accessibility;
  static const IconData storage = LucideIcons.database;
  static const IconData help = LucideIcons.circleHelp;
  static const IconData rate = LucideIcons.star;
  static const IconData deleteAccount = LucideIcons.trash2;
  static const IconData devices = LucideIcons.smartphone;
  static const IconData refresh = LucideIcons.refreshCw;
  static const IconData edit = LucideIcons.pencil;
  static const IconData appLock = LucideIcons.fingerprint;
  static const IconData report = LucideIcons.flag;
  static const IconData info = LucideIcons.info;
  static const IconData legal = LucideIcons.scrollText;
  static const IconData quietHours = LucideIcons.bellOff;
}
