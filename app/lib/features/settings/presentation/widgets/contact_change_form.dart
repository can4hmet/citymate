import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/controls/orbit_dots.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum ContactStep { entry, current, next }

class ContactChangeForm extends StatelessWidget {
  const ContactChangeForm({
    required this.step,
    required this.loaded,
    required this.current,
    required this.pending,
    required this.input,
    required this.busy,
    required this.error,
    required this.onBack,
    required this.onChanged,
    required this.submit,
    this.phone = false,
    this.options,
    super.key,
  });

  final ContactStep step;
  final bool loaded;
  final String? current;
  final String? pending;
  final bool phone;
  final TextEditingController input;
  final bool busy;
  final String? error;
  final VoidCallback onBack;
  final VoidCallback onChanged;
  final VoidCallback? submit;
  final Widget? options;

  bool get _verify => step != ContactStep.entry;

  String get _header {
    if (phone) return _verify ? 'Telefon doğrulama' : 'Telefon numarası';
    return _verify ? 'E-posta doğrulama' : 'E-posta değişikliği';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? AppColors.gradientTop : colors.brand;
    return Scaffold(
      backgroundColor: dark ? colors.background : colors.surface,
      body: Stack(
        children: [
          Container(
            height: 310,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.gradientTop.withValues(alpha: .12),
                  AppColors.gradientTop.withValues(alpha: 0),
                ],
              ),
            ),
            foregroundDecoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(.84, -.7),
                radius: .93,
                colors: [
                  AppColors.gradientTop.withValues(alpha: .24),
                  AppColors.gradientTop.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                SettingsHeader(
                  transparent: true,
                  title: _header,
                  onBack: onBack,
                  action: options,
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: LayoutBuilder(
                        builder: (_, box) => CustomScrollView(
                          slivers: [
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: _content(
                                context,
                                accent,
                                box.maxWidth - 48,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, Color accent, double width) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 6, 24, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            alignment: Alignment.topCenter,
            children: [
              _Envelope(verify: _verify, phone: phone),
              if (_verify && current != null)
                Positioned(
                  right: 0,
                  top: 8,
                  child: Text(
                    '${step.index} / 2',
                    style: AppTextStyles.bodySmall
                        .weighted(FontWeight.w700)
                        .copyWith(
                          color: colors.textSecondary,
                        ),
                  ),
                ),
            ],
          ),
          if (loaded) ...[
            _description(context),
            SizedBox(height: _verify ? 28 : 29),
            _field(context, accent, width),
          ],
          if (error case final message?)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(color: colors.error),
                ),
              ),
            ),
          const SizedBox(height: 24),
          const Spacer(),
          _button(context),
        ],
      ),
    );
  }

  Widget _description(BuildContext context) {
    final colors = context.colors;
    final title = switch ((phone, step)) {
      (false, ContactStep.entry) => 'Yeni e-posta adresin',
      (false, ContactStep.current) => 'Mevcut adresini doğrula',
      (false, ContactStep.next) => 'Yeni adresini doğrula',
      (true, ContactStep.entry) =>
        current == null ? 'Telefon numaran' : 'Yeni telefon numaran',
      (true, ContactStep.current) => 'Mevcut numaranı doğrula',
      (true, ContactStep.next) => 'Yeni numaranı doğrula',
    };
    final style = AppTextStyles.body.copyWith(
      fontSize: 15.4,
      height: 1.57,
      letterSpacing: -.32,
      color: colors.textSecondary,
    );
    final address = style
        .weighted(FontWeight.w700)
        .copyWith(color: colors.textPrimary);
    final resume =
        !phone &&
        !_verify &&
        input.text.trim().toLowerCase() == pending?.toLowerCase();
    return Column(
      children: [
        const SizedBox(height: 12),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.body
                .weighted(FontWeight.w800)
                .copyWith(
                  fontSize: 26,
                  height: 1.2,
                  letterSpacing: -1,
                  color: colors.textPrimary,
                ),
          ),
        ),
        const SizedBox(height: 11),
        if (_verify) ...[
          Text(
            (step == ContactStep.next ? pending ?? current : current)!,
            textAlign: TextAlign.center,
            style: address,
          ),
          Text(
            phone
                ? 'numarasına gelen 6 haneli SMS kodunu gir.'
                : 'adresine gelen 6 haneli kodu gir.',
            textAlign: TextAlign.center,
            style: style,
          ),
        ] else if (phone && current == null)
          Text(
            'Türkiye’deki cep telefonu numarana SMS ile 6 haneli bir kod göndereceğiz.',
            textAlign: TextAlign.center,
            style: style,
          )
        else
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: phone ? 'Mevcut numaran ' : 'Mevcut adresin '),
                TextSpan(text: current, style: address),
                TextSpan(
                  text: phone
                      ? '.\nÖnce bu numaraya, sonra yeni numarana SMS ile birer kod göndereceğiz.'
                      : resume
                      ? '.\nGönderdiğimiz kodlarla devam edebilirsin.'
                      : '.\nHer iki adrese de birer kod göndereceğiz.',
                ),
              ],
            ),
            style: style,
            textAlign: TextAlign.center,
          ),
      ],
    );
  }

  // Align the real glyphs and native caret to the six underlines. Measure
  // a single tabular digit, never the code, at the user's text scale.
  TextStyle _digits(BuildContext context, double width) {
    final slot = (width - 4) / 6; // leave space for the caret
    final style = AppTextStyles.body
        .weighted(FontWeight.w700)
        .copyWith(
          fontSize: 30,
          height: 1.5,
          color: context.colors.textPrimary,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    final glyph = TextPainter(
      text: TextSpan(text: '0', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final size = glyph.width;
    glyph.dispose();
    final scale = math.min<double>(1, (slot - 6) / size);
    return style.copyWith(
      fontSize: 30 * scale,
      letterSpacing: slot - size * scale,
    );
  }

  Widget _field(BuildContext context, Color accent, double width) {
    final colors = context.colors;
    // Native hit testing counts trailing letter spacing as part of a
    // glyph. Snap taps to the visible slot, leaving long-press selection,
    // paste and hardware keyboard navigation to the real TextField.
    int? caret;
    final field = Semantics(
      label: _verify
          ? 'Altı haneli doğrulama kodu'
          : phone
          ? 'Cep telefonu numarası'
          : 'Yeni e-posta adresi',
      child: TextField(
        key: ValueKey(step),
        controller: input,
        autofocus: true,
        readOnly: busy,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        keyboardType: _verify
            ? TextInputType.number
            : phone
            ? TextInputType.phone
            : TextInputType.emailAddress,
        autofillHints: _verify ? const [AutofillHints.oneTimeCode] : null,
        textInputAction: TextInputAction.done,
        scrollPadding: const EdgeInsets.only(bottom: 120),
        inputFormatters: _verify
            ? [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ]
            : null,
        decoration: null,
        textDirection: TextDirection.ltr,
        cursorColor: accent,
        style: _verify
            ? _digits(context, width)
            : AppTextStyles.bodyLarge
                  .weighted(FontWeight.w600)
                  .copyWith(color: colors.textPrimary, letterSpacing: -.4),
        onTap: !_verify || busy
            ? null
            : () {
                if (caret case final offset?) {
                  input.selection = TextSelection.collapsed(
                    offset: math.min(offset, input.text.length),
                  );
                }
              },
        onChanged: (_) => onChanged(),
        onSubmitted: _verify ? null : (_) => submit?.call(),
      ),
    );
    if (!_verify) {
      return Container(
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: accent, width: 1.5),
          boxShadow: [
            BoxShadow(color: accent.withValues(alpha: .09), spreadRadius: 4),
          ],
        ),
        child: Row(
          children: [
            Icon(
              phone ? AppIcons.phone : AppIcons.atSign,
              size: 21,
              color: accent,
            ),
            const SizedBox(width: 11),
            Expanded(child: field),
          ],
        ),
      );
    }
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Listener(
          onPointerDown: (event) {
            caret = (event.localPosition.dx * 6 / (width - 4)).round();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            alignment: Alignment.center,
            child: field,
          ),
        ),
        IgnorePointer(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Row(
              spacing: 12,
              children: [
                for (var i = 0; i < 6; i++)
                  Expanded(
                    child: Container(
                      height: 2,
                      color: error == null ? accent : colors.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _button(BuildContext context) {
    final colors = context.colors;
    final label = !loaded
        ? 'Tekrar dene'
        : _verify
        ? 'Kontrol et'
        : 'Devam et';
    final active = submit != null || busy;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        gradient: active
            ? const LinearGradient(
                begin: Alignment(-1, -.4),
                end: Alignment(1, .4),
                colors: [AppColors.brand, AppColors.gradientBottom],
              )
            : null,
        color: active ? null : colors.surfaceMuted,
        shadows: active
            ? [
                BoxShadow(
                  color: colors.brand.withValues(alpha: .15),
                  offset: const Offset(0, 6),
                  blurRadius: 14,
                ),
              ]
            : null,
      ),
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          disabledForegroundColor: busy ? colors.onBrand : colors.textPrimary,
          minimumSize: const Size(44, 55),
          textStyle: AppTextStyles.bodyLarge
              .weighted(FontWeight.w800)
              .copyWith(letterSpacing: -.4, fontSize: 16.7),
          shape: const StadiumBorder(),
        ),
        onPressed: submit,
        child: busy && !context.reducedMotion
            ? Semantics(
                label: 'Lütfen bekle',
                liveRegion: true,
                child: OrbitDots(color: colors.onBrand),
              )
            : Text(busy ? 'Lütfen bekle' : label),
      ),
    );
  }
}

class _Envelope extends StatelessWidget {
  const _Envelope({required this.verify, required this.phone});
  final bool phone;
  final bool verify;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 158,
      height: 110,
      child: Stack(
        children: [
          SvgPicture.string(_illustration, width: 158),
          Positioned(
            right: 21,
            bottom: 10,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppGradients.diagonal,
                border: Border.all(color: AppColors.onBrand, width: 3),
              ),
              child: Transform.rotate(
                angle: verify || phone ? 0 : -math.pi / 4,
                child: Icon(
                  verify
                      ? AppIcons.shield
                      : phone
                      ? AppIcons.phone
                      : AppIcons.proceed,
                  size: 26,
                  color: AppColors.onBrand,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  // Approved B envelope artwork, kept as an isolated SVG.
  static const _illustration = '''
<svg xmlns="http://www.w3.org/2000/svg" width="158" height="111" viewBox="0 0 158 111" fill="none"><defs>
 <linearGradient id="seal" x1="0" y1="0" x2="40%" y2="100%"><stop stop-color="#7ac6ff"/><stop offset="1" stop-color="#187df1"/></linearGradient>
 <linearGradient id="flap" x1="0" y1="0" x2="40%" y2="100%"><stop stop-color="#5cb0ff"/><stop offset="1" stop-color="#1454dc"/></linearGradient>
 <linearGradient id="pap" x1="0" y1="0" x2="16%" y2="100%"><stop stop-color="white"/><stop offset="1" stop-color="#d4e9ff"/></linearGradient></defs>
 <path d="M13 42q-8 0-8 8 0-8-8-8 8 0 8-8 0 8 8 8M131 15q-6 0-6 6 0-6-6-6 6 0 6-6 0 6 6 6" fill="#70b4ff" transform="translate(10 -4)"/>
 <circle cx="35" cy="87" r="2" fill="#4999ff"/><circle cx="146" cy="54" r="2.5" fill="#79b5f8"/><circle cx="37" cy="17" r="3" fill="#acd8ff"/>
 <g transform="rotate(-9 80 56)">
 <path d="M39 45q0-5 5-9L74 13q5-4 10 0l30 23q5 4 5 9v43H39Z" fill="#246ae4"/>
 <rect x="46" y="18" width="66" height="62" rx="7" fill="url(#pap)" stroke="#c7e1ff"/>
 <path d="M58 32h27M58 41h40M58 50h33" stroke="#99cafa" stroke-width="4" stroke-linecap="round"/>
 <path d="m39 41 40 28 40-28v42q0 10-10 10H49q-10 0-10-10Z" fill="url(#seal)"/>
 <path d="m40 88 33-24q6-4 12 0l33 24q-2 5-9 5H49q-7 0-9-5Z" fill="url(#flap)"/>
 </g></svg>
''';
}
