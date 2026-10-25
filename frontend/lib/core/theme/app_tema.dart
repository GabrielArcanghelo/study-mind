import 'package:flutter/material.dart';

import 'app_cores.dart';
import 'app_medidas.dart';
import 'cores_study_mind.dart';

/// Tema do app (Material 3) do redesign v2.
///
/// O `ColorScheme` é montado **à mão** a partir dos tokens de `AppCores`, em vez
/// de `ColorScheme.fromSeed`: o `fromSeed` calcula tons automaticamente e não
/// chegaria aos hexadecimais exatos do design. O que o Material não tem
/// (sucesso, chama, IA...) vai na extensão `CoresStudyMind`.
abstract final class AppTema {
  static ThemeData get claro => _criar(_esquemaClaro, CoresStudyMind.claro);
  static ThemeData get escuro => _criar(_esquemaEscuro, CoresStudyMind.escuro);

  static const _esquemaClaro = ColorScheme(
    brightness: Brightness.light,
    primary: AppCores.primaria,
    onPrimary: AppCores.branco,
    primaryContainer: AppCores.primariaSuave,
    onPrimaryContainer: AppCores.primariaTextoSuave,
    secondary: AppCores.ia,
    onSecondary: AppCores.branco,
    secondaryContainer: AppCores.iaSuave,
    onSecondaryContainer: AppCores.iaTexto,
    tertiary: AppCores.sucesso,
    onTertiary: AppCores.branco,
    tertiaryContainer: AppCores.sucessoSuave,
    onTertiaryContainer: AppCores.sucessoForte,
    error: AppCores.erro,
    onError: AppCores.branco,
    errorContainer: AppCores.erroSuave,
    onErrorContainer: AppCores.erroTexto,
    surface: AppCores.superficie,
    onSurface: AppCores.tinta,
    onSurfaceVariant: AppCores.textoSuave,
    surfaceContainerLowest: AppCores.superficie,
    surfaceContainerLow: AppCores.fundo,
    surfaceContainer: AppCores.trilho,
    surfaceContainerHigh: AppCores.trilho,
    surfaceContainerHighest: AppCores.trilho,
    outline: AppCores.bordaCampo,
    outlineVariant: AppCores.borda,
    inverseSurface: AppCores.tinta,
    onInverseSurface: AppCores.textoEscuro,
    inversePrimary: AppCores.primariaNoEscuro,
    shadow: AppCores.tinta,
    scrim: AppCores.veu,
    surfaceTint: AppCores.superficie,
  );

  static const _esquemaEscuro = ColorScheme(
    brightness: Brightness.dark,
    primary: AppCores.primariaNoEscuro,
    onPrimary: AppCores.fundoEscuro,
    primaryContainer: AppCores.primariaSuaveEscura,
    onPrimaryContainer: AppCores.primariaTextoSuaveEscura,
    secondary: AppCores.iaEscura,
    onSecondary: AppCores.fundoEscuro,
    secondaryContainer: AppCores.iaSuaveEscura,
    onSecondaryContainer: AppCores.iaTextoEscura,
    tertiary: AppCores.sucessoEscuro,
    onTertiary: AppCores.fundoEscuro,
    tertiaryContainer: AppCores.sucessoSuaveEscuro,
    onTertiaryContainer: AppCores.sucessoTextoEscuro,
    error: AppCores.erroEscuro,
    onError: AppCores.fundoEscuro,
    errorContainer: AppCores.erroSuaveEscuro,
    onErrorContainer: AppCores.erroTextoEscuro,
    surface: AppCores.superficieEscura,
    onSurface: AppCores.textoEscuro,
    onSurfaceVariant: AppCores.textoEscuroSuave,
    surfaceContainerLowest: AppCores.fundoEscuro,
    surfaceContainerLow: AppCores.fundoEscuro,
    surfaceContainer: AppCores.trilhoEscuro,
    surfaceContainerHigh: AppCores.trilhoEscuro,
    surfaceContainerHighest: AppCores.trilhoEscuro,
    outline: AppCores.bordaCampoEscura,
    outlineVariant: AppCores.bordaEscura,
    inverseSurface: AppCores.textoEscuro,
    onInverseSurface: AppCores.tinta,
    inversePrimary: AppCores.primaria,
    shadow: AppCores.fundoEscuro,
    scrim: AppCores.veu,
    surfaceTint: AppCores.superficieEscura,
  );

  static ThemeData _criar(ColorScheme cores, CoresStudyMind sm) {
    final textos = _textos(sm);
    final raioCampo = BorderRadius.circular(AppRaios.campo);
    const alturaBotao = Size.fromHeight(52);
    final formaBotao = RoundedRectangleBorder(borderRadius: raioCampo);
    final rotuloBotao = textos.labelLarge;

    OutlineInputBorder bordaCampo(Color cor, double largura) =>
        OutlineInputBorder(
          borderRadius: raioCampo,
          borderSide: BorderSide(color: cor, width: largura),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: cores.brightness,
      colorScheme: cores,
      extensions: [sm],
      scaffoldBackgroundColor: sm.fundo,
      canvasColor: sm.fundo,
      fontFamily: AppFontes.texto,
      textTheme: textos,
      dividerColor: sm.borda,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: sm.fundo,
        foregroundColor: sm.tinta,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppEspacos.margemTela,
        titleTextStyle: textos.titleLarge,
        iconTheme: IconThemeData(color: sm.texto2, size: 22),
      ),
      iconTheme: IconThemeData(color: sm.texto2, size: 22),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: alturaBotao,
          shape: formaBotao,
          textStyle: rotuloBotao,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          backgroundColor: sm.primaria,
          foregroundColor: sm.noPrimaria,
          disabledBackgroundColor: sm.trilho,
          disabledForegroundColor: sm.textoSuave,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: alturaBotao,
          shape: formaBotao,
          textStyle: rotuloBotao,
          elevation: 0,
          backgroundColor: sm.superficie,
          foregroundColor: sm.tinta,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: alturaBotao,
          shape: formaBotao,
          textStyle: rotuloBotao,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          backgroundColor: sm.superficie,
          foregroundColor: sm.tinta,
          side: BorderSide(color: sm.bordaCampo, width: 1.5),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          shape: formaBotao,
          foregroundColor: sm.primaria,
          textStyle: rotuloBotao?.copyWith(fontSize: 15),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: sm.texto2,
          minimumSize: const Size(44, 44),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: sm.primaria,
        foregroundColor: sm.noPrimaria,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        extendedSizeConstraints: const BoxConstraints.tightFor(height: 56),
        extendedTextStyle: rotuloBotao,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: sm.superficie,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: textos.bodyMedium?.copyWith(
          color: sm.texto2,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: textos.bodyMedium?.copyWith(
          color: sm.texto2,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: textos.bodyMedium?.copyWith(color: sm.textoSuave),
        helperStyle: textos.bodySmall,
        errorStyle: textos.bodySmall?.copyWith(
          color: sm.erroTexto,
          fontWeight: FontWeight.w500,
        ),
        prefixIconColor: sm.textoSuave,
        suffixIconColor: sm.textoSuave,
        border: bordaCampo(sm.bordaCampo, 1.5),
        enabledBorder: bordaCampo(sm.bordaCampo, 1.5),
        focusedBorder: bordaCampo(sm.primaria, 2),
        errorBorder: bordaCampo(sm.erro, 2),
        focusedErrorBorder: bordaCampo(sm.erro, 2),
        disabledBorder: bordaCampo(sm.borda, 1.5),
      ),
      cardTheme: CardThemeData(
        color: sm.superficie,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRaios.cartao),
          side: BorderSide(color: sm.borda),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: sm.texto2,
        textColor: sm.tinta,
        titleTextStyle: textos.titleMedium,
        subtitleTextStyle: textos.bodySmall,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRaios.cartao),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: sm.superficie,
        selectedColor: sm.primariaSuave,
        disabledColor: sm.trilho,
        checkmarkColor: sm.primaria,
        deleteIconColor: sm.texto2,
        labelStyle: textos.labelMedium?.copyWith(color: sm.texto2),
        secondaryLabelStyle: textos.labelMedium?.copyWith(
          color: sm.primariaTextoSuave,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        side: WidgetStateBorderSide.resolveWith(
          (estados) => BorderSide(
            color: estados.contains(WidgetState.selected)
                ? sm.primaria
                : sm.bordaCampo,
            width: 1.5,
          ),
        ),
        showCheckmark: true,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: sm.superficie,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRaios.folha),
        ),
        titleTextStyle: textos.titleLarge,
        contentTextStyle: textos.bodyMedium?.copyWith(color: sm.texto2),
        barrierColor: AppCores.veu,
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: sm.superficie,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: sm.superficie,
        modalBarrierColor: AppCores.veu,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: sm.alca,
        dragHandleSize: const Size(40, 5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRaios.folha),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: sm.superficie,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: sm.primariaSuave,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRaios.pilula),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (estados) => textos.labelMedium?.copyWith(
            fontWeight: estados.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
            color: estados.contains(WidgetState.selected)
                ? sm.primaria
                : sm.textoSuave,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (estados) => IconThemeData(
            size: 22,
            color: estados.contains(WidgetState.selected)
                ? sm.primaria
                : sm.textoSuave,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: sm.tinta,
        contentTextStyle: textos.bodyMedium?.copyWith(color: sm.fundo),
        actionTextColor: cores.inversePrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRaios.campo),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: sm.primaria,
        linearTrackColor: sm.trilho,
        circularTrackColor: sm.trilho,
      ),
      dividerTheme: DividerThemeData(color: sm.borda, thickness: 1, space: 1),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: sm.bordaCampo, width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: sm.superficie,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRaios.campo),
          side: BorderSide(color: sm.borda),
        ),
        textStyle: textos.bodyMedium,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: textos.bodyMedium,
        menuStyle: MenuStyle(
          backgroundColor: WidgetStateProperty.all(sm.superficie),
          surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRaios.campo),
            ),
          ),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: sm.superficie,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRaios.folha),
        ),
        headerBackgroundColor: sm.superficie,
        headerForegroundColor: sm.tinta,
        headerHeadlineStyle: textos.headlineSmall,
        headerHelpStyle: textos.labelSmall?.copyWith(color: sm.textoSuave),
        weekdayStyle: textos.labelMedium?.copyWith(color: sm.textoSuave),
        dayStyle: textos.bodyMedium,
        todayForegroundColor: WidgetStateProperty.resolveWith(
          (estados) => estados.contains(WidgetState.selected)
              ? sm.noPrimaria
              : sm.primaria,
        ),
        todayBorder: BorderSide(color: sm.primaria, width: 1.5),
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (estados) => estados.contains(WidgetState.selected)
              ? sm.noPrimaria
              : estados.contains(WidgetState.disabled)
              ? sm.bordaCampo
              : sm.tinta,
        ),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (estados) =>
              estados.contains(WidgetState.selected) ? sm.primaria : null,
        ),
        rangePickerBackgroundColor: sm.superficie,
        rangePickerSurfaceTintColor: Colors.transparent,
        rangePickerHeaderBackgroundColor: sm.superficie,
        rangePickerHeaderForegroundColor: sm.tinta,
        rangePickerHeaderHeadlineStyle: textos.headlineSmall,
        rangePickerHeaderHelpStyle: textos.labelSmall?.copyWith(
          color: sm.textoSuave,
        ),
        rangeSelectionBackgroundColor: sm.primariaSuave,
        rangePickerShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRaios.folha),
        ),
        dividerColor: sm.borda,
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: sm.texto2),
        confirmButtonStyle: TextButton.styleFrom(foregroundColor: sm.primaria),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: sm.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRaios.folha),
        ),
        dialBackgroundColor: sm.trilho,
        hourMinuteShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRaios.campo),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: sm.tinta,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: textos.bodySmall?.copyWith(color: sm.fundo),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: sm.erro,
        textColor: AppCores.branco,
      ),
    );
  }

  /// Tipografia da seção 3: Plus Jakarta Sans em títulos, números e botões;
  /// Inter no texto corrido, campos e rótulos.
  static TextTheme _textos(CoresStudyMind sm) {
    TextStyle jakarta(double tamanho, FontWeight peso, {double? altura}) =>
        TextStyle(
          fontFamily: AppFontes.titulos,
          fontSize: tamanho,
          fontWeight: peso,
          height: altura,
          color: sm.tinta,
        );
    TextStyle inter(double tamanho, FontWeight peso, {double? altura}) =>
        TextStyle(
          fontFamily: AppFontes.texto,
          fontSize: tamanho,
          fontWeight: peso,
          height: altura,
          color: sm.tinta,
        );

    return TextTheme(
      displayLarge: jakarta(60, FontWeight.w700, altura: 1).copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
        letterSpacing: -1.2,
      ),
      displayMedium: jakarta(44, FontWeight.w800, altura: 1.1),
      displaySmall: jakarta(34, FontWeight.w800, altura: 1.1),
      headlineLarge: jakarta(30, FontWeight.w800, altura: 1.2),
      headlineMedium: jakarta(
        27,
        FontWeight.w800,
        altura: 1.2,
      ).copyWith(letterSpacing: -0.54),
      headlineSmall: jakarta(23, FontWeight.w800, altura: 1.25),
      titleLarge: jakarta(19, FontWeight.w700, altura: 1.3),
      titleMedium: inter(15, FontWeight.w600, altura: 1.35),
      titleSmall: inter(14, FontWeight.w600, altura: 1.35),
      bodyLarge: inter(16, FontWeight.w400, altura: 1.65),
      bodyMedium: inter(14.5, FontWeight.w400, altura: 1.5),
      bodySmall: inter(
        12.5,
        FontWeight.w400,
        altura: 1.4,
      ).copyWith(color: sm.textoSuave),
      labelLarge: jakarta(15.5, FontWeight.w700, altura: 1.2),
      labelMedium: inter(12, FontWeight.w600, altura: 1.3),
      labelSmall: inter(
        12,
        FontWeight.w700,
        altura: 1.3,
      ).copyWith(letterSpacing: 0.72, color: sm.textoSuave),
    );
  }
}
