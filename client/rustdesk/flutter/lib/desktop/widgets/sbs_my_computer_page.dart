import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_design_system.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:provider/provider.dart';

class SbsMyComputerPage extends StatefulWidget {
  const SbsMyComputerPage({
    super.key,
    required this.serviceStatus,
    required this.onRefreshPassword,
    required this.onOpenSecurity,
    this.generatingPasswordLabel = 'Generating ...',
  });

  final Widget serviceStatus;
  final VoidCallback onRefreshPassword;
  final VoidCallback onOpenSecurity;
  final String generatingPasswordLabel;

  @override
  State<SbsMyComputerPage> createState() => _SbsMyComputerPageState();
}

class _SbsMyComputerPageState extends State<SbsMyComputerPage> {
  bool _showPassword = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth < 720 ? constraints.maxWidth : 720.0;
      return SingleChildScrollView(
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SbsCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('ESTE COMPUTADOR',
                          style: TextStyle(
                              color: SbsPalette.accent,
                              fontSize: 10,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Text(Platform.localHostname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: SbsPalette.text,
                              fontSize: 18,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      widget.serviceStatus,
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SbsCard(
                  padding: const EdgeInsets.fromLTRB(18, 14, 10, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('ID SBS',
                          style: TextStyle(
                              color: SbsPalette.secondaryText,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Consumer<ServerModel>(
                        builder: (context, model, _) => Row(children: [
                          Expanded(
                            child: ValueListenableBuilder<TextEditingValue>(
                              valueListenable: model.serverId,
                              builder: (context, value, _) => SelectableText(
                                value.text.isEmpty ? '—' : value.text,
                                maxLines: 1,
                                style: const TextStyle(
                                    color: SbsPalette.text,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copiar ID',
                            onPressed: model.serverId.text.isEmpty
                                ? null
                                : () async {
                                    await Clipboard.setData(ClipboardData(
                                        text: model.serverId.text));
                                  },
                            icon: const Icon(Icons.copy_rounded),
                          ),
                        ]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Consumer<ServerModel>(
                  builder: (context, model, _) =>
                      _buildPasswordCard(model, widget.generatingPasswordLabel),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: widget.onOpenSecurity,
                  icon: const Icon(Icons.shield_outlined, size: 18),
                  label: const Text('Configurar autorização e senhas'),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    foregroundColor: SbsPalette.text,
                    side: const BorderSide(color: SbsPalette.outline),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildPasswordCard(ServerModel model, String generatingPasswordLabel) {
    final hasTemporaryPassword = model.approveMode != 'click' &&
        model.verificationMethod != kUsePermanentPassword;
    final isApprovalOnly = model.approveMode == 'click';
    final label = isApprovalOnly
        ? 'Acesso por aprovação local'
        : model.verificationMethod == kUsePermanentPassword
            ? 'Senha permanente ativa'
            : 'Senha temporária';
    final password = model.serverPasswd.text;
    final passwordReady = password.isNotEmpty &&
        password != '-' &&
        password != generatingPasswordLabel;

    return SbsCard(
      padding: const EdgeInsets.fromLTRB(18, 14, 10, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('AUTENTICAÇÃO',
            style: TextStyle(
                color: SbsPalette.secondaryText,
                fontSize: 11,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    color: SbsPalette.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
          ),
          if (hasTemporaryPassword && passwordReady) ...[
            IconButton(
              tooltip: _showPassword ? 'Ocultar senha' : 'Mostrar senha',
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(_showPassword
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded),
            ),
            IconButton(
              tooltip: 'Copiar senha temporária',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: password));
              },
              icon: const Icon(Icons.copy_rounded),
            ),
            IconButton(
              tooltip: 'Renovar senha temporária',
              onPressed: widget.onRefreshPassword,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ]),
        if (hasTemporaryPassword)
          Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 2),
            child: Text(
              passwordReady
                  ? (_showPassword ? password : '••••••••')
                  : 'Senha temporária indisponível',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: SbsPalette.accent,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1),
            ),
          )
        else
          Text(
            isApprovalOnly
                ? 'O computador solicitará aprovação antes de permitir o acesso.'
                : 'A credencial permanente não é exibida nesta tela.',
            style:
                const TextStyle(color: SbsPalette.secondaryText, fontSize: 12),
          ),
      ]),
    );
  }
}
