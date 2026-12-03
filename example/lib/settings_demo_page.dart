import 'package:easy_design_system/easy_design_system.dart';
import 'package:easy_design_system/eds_setting_kit.dart';
import 'package:flutter/material.dart';

class SettingsDemoPage extends StatelessWidget {
  const SettingsDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return EdsPage(
      '设置',
      subtitle: '管理应用偏好',
      showsBackground: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SettingKitDemo(),
          EdsPageSection(
            '账户',
            subtitle: 'Pro 订阅有效',
            showsDivider: true,
            child: EdsGroup(
              '同步',
              child: Column(
                children: [
                  EdsSettingRow(
                    '自动同步',
                    subtitle: '仅在 Wi-Fi 下传输',
                    trailing: EdsToggle(
                      isOn: true,
                      label: '启用',
                      onChanged: (value) {},
                    ),
                  ),
                  const EdsValueRow('存储空间', value: '128 GB'),
                  EdsInlineField(
                    '显示名称',
                    child: TextField(
                      controller: TextEditingController(text: '蓝鲸'),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          EdsPageSection(
            '外观',
            showsDivider: true,
            child: Column(
              children: [
                EdsHeroPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const EdsPageTitle('升级 Pro'),
                      const EdsCaptionText('解锁无限画布、团队协作与云同步'),
                      const SizedBox(height: 16),
                      EdsButton(
                        '立即升级',
                        role: EdsButtonRole.done,
                        icon: Icons.check,
                        action: () {},
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const EdsGroup(
                  '标签',
                  style: EdsGroupStyle.subtle,
                  child: EdsPillFlow(['设计', '原型', '协作', '云端']),
                ),
                const SizedBox(height: 16),
                const EdsComparisonSection(
                  features: [
                    ('无限画布', true, true),
                    ('团队协作', false, true),
                    ('云同步', false, true),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingKitDemo extends StatefulWidget {
  const _SettingKitDemo();

  @override
  State<_SettingKitDemo> createState() => _SettingKitDemoState();
}

class _SettingKitDemoState extends State<_SettingKitDemo> {
  late final EdsSettingSession _session;

  @override
  void initState() {
    super.initState();
    final sync = EdsSettingKey<bool>('sync', defaultValue: false);
    final pause = EdsSettingKey<int>('pause', defaultValue: 300);
    final name = EdsSettingKey<String>('name', defaultValue: '示例');
    final theme = EdsSettingKey<String>('theme', defaultValue: 'system');
    _session = EdsSettingSession(
      store: EdsInMemoryStore(),
      page: EdsSettingPage(
        id: 'demo',
        title: 'SettingKit',
        subtitle: '配置驱动设置页 · 内存存储示例',
        sections: [
          EdsSettingSection(
            id: 'general',
            header: '即时提交',
            items: [
              EdsSettingItem(
                id: 'sync',
                title: '自动同步',
                source: EdsStoredSetting(sync),
                control: const EdsSettingToggle(),
              ),
            ],
          ),
          EdsSettingSection(
            id: 'editor',
            header: '暂存提交',
            commit: EdsCommitPolicy.stagedSection,
            items: [
              EdsSettingItem(
                id: 'name',
                title: '显示名称',
                source: EdsStoredSetting(name),
                control: const EdsSettingTextField(),
                visibility: EdsSettingVisibility.shownWhen(
                  EdsSettingCondition.equals(sync, true),
                ),
              ),
              EdsSettingItem(
                id: 'pause',
                title: '语音停顿',
                source: EdsStoredSetting(pause),
                control: EdsSettingNumber<int>(
                  min: 100,
                  max: 500,
                  step: 10,
                  suffix: 'ms',
                ),
              ),
              EdsSettingItem(
                id: 'theme',
                title: '主题',
                source: EdsStoredSetting(theme),
                control: EdsSettingChoice<String>(const [
                  EdsSettingOption('system', '跟随系统'),
                  EdsSettingOption('light', '浅色'),
                  EdsSettingOption('dark', '深色'),
                ]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EdsSettingPageView(
        session: _session,
        showsSearch: true,
        showsDiagnostics: true,
      );
}
