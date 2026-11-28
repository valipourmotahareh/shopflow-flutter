import '../../../../l10n/app_localizations.dart';

String formatToman(int priceInRials, {AppLocalizations? l10n}) {
  final whole = (priceInRials ~/ 10).toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]}٬',
  );
  final remainder = priceInRials.abs() % 10;
  final amount = remainder == 0 ? whole : '$whole٫$remainder';
  const persianDigits = '۰۱۲۳۴۵۶۷۸۹';
  final localized = amount.replaceAllMapped(
    RegExp(r'\d'),
    (match) => persianDigits[int.parse(match[0] ?? '0')],
  );
  return l10n?.catalogToman(
        l10n.localeName == 'fa'
            ? localized
            : amount.replaceAll('٬', ',').replaceAll('٫', '.'),
      ) ??
      '$localized تومان';
}
