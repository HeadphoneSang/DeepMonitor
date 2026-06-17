import 'package:flutter/material.dart';
import '../config/constants.dart';

/// 账户新增/编辑表单
class AccountEditor extends StatefulWidget {
  final String? initialName;
  final String? initialApiKey;
  final bool isEditing;

  const AccountEditor({
    super.key,
    this.initialName,
    this.initialApiKey,
    this.isEditing = false,
  });

  @override
  State<AccountEditor> createState() => _AccountEditorState();
}

class _AccountEditorState extends State<AccountEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _apiKeyController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _apiKeyController = TextEditingController(text: widget.initialApiKey ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: '账户别名'),
            maxLength: AppConstants.maxAliasLength,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? '请输入账户别名' : null,
          ),
          const SizedBox(height: AppConstants.spacingMd),
          TextFormField(
            controller: _apiKeyController,
            decoration: const InputDecoration(labelText: 'API Key'),
            obscureText: true,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? '请输入 API Key' : null,
          ),
        ],
      ),
    );
  }
}
