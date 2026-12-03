/// Easy Design System — a Flutter port of the Swift `EasyDesignSystem`
/// package for HarmonyOS-style, token-driven, multi-adaptive UI.
///
/// Start from [EdsTheme] to configure tokens, wrap your app in
/// [EdsThemeScope], then compose pages from the `Eds*` widgets. The
/// `easyDesign` extension offers one-call semantic styling.
library;

export 'src/color/eds_color_seeds.dart';
export 'src/color/eds_color_style.dart';
export 'src/color/eds_layer.dart';
export 'src/color/eds_semantic_overrides.dart';
export 'src/color/eds_semantic_colors.dart';

export 'src/adaptive/eds_interaction_profile.dart';
export 'src/adaptive/eds_resolved_metrics.dart';
export 'src/adaptive/eds_size_class.dart';
export 'src/easy/eds_easy.dart';
export 'src/easy/eds_easy_extension.dart';
export 'src/easy/eds_easy_recipe.dart';
export 'src/easy/eds_easy_style.dart';
export 'src/primitives/eds_font.dart';
export 'src/primitives/eds_surface.dart';
export 'src/theme/eds_preset_theme.dart';
export 'src/theme/eds_resolved_theme.dart';
export 'src/theme/eds_theme.dart';
export 'src/theme/eds_theme_data.dart';
export 'src/theme/eds_theme_json.dart';
export 'src/theme/eds_theme_scope.dart';
export 'src/tokens/eds_color_hex.dart';
export 'src/tokens/eds_color_scheme.dart';
export 'src/tokens/eds_design_tokens.dart';
export 'src/widgets/eds_badge.dart';
export 'src/widgets/eds_button.dart';
export 'src/widgets/eds_card.dart';
export 'src/widgets/eds_collapsible_section.dart';
export 'src/widgets/eds_comparison_section.dart';
export 'src/widgets/eds_dialogs.dart';
export 'src/widgets/eds_group.dart';
export 'src/widgets/eds_form_controls.dart';
export 'src/widgets/eds_hero_panel.dart';
export 'src/widgets/eds_menu.dart';
export 'src/widgets/eds_icon_mark.dart';
export 'src/widgets/eds_page.dart';
export 'src/widgets/eds_page_section.dart';
export 'src/widgets/eds_pills.dart';
export 'src/widgets/eds_rows.dart';
export 'src/widgets/eds_section.dart';
export 'src/widgets/eds_sidebar.dart';
export 'src/widgets/eds_states.dart';
export 'src/widgets/eds_text.dart';
export 'src/widgets/eds_toggle.dart';

export 'src/components/action/eds_command_group.dart';
export 'src/components/action/eds_command_popover.dart';
export 'src/components/action/eds_split_button.dart';
export 'src/components/action/eds_action_bar.dart';
export 'src/components/action/eds_action_item.dart';
export 'src/components/action/eds_action_shortcut.dart';
export 'src/components/navigation/eds_breadcrumb.dart';
export 'src/components/progress/eds_progress_status_bar.dart';
export 'src/components/progress/eds_circular_progress.dart';
export 'src/components/progress/eds_circular_progress_button.dart';
export 'src/components/progress/eds_circular_progress_style.dart';
export 'src/components/input/eds_value_scale.dart';
export 'src/components/input/eds_value_picker_style.dart';
export 'src/components/input/eds_value_picker.dart';
export 'src/components/input/eds_duration_picker.dart';
export 'src/components/text/eds_font_scale.dart';
export 'src/components/text/eds_font_zoom_controller.dart';
export 'src/components/text/eds_text_editor.dart';
