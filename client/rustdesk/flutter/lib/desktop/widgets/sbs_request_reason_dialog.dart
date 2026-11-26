import 'dart:convert';

import 'package:flutter/material.dart';

const sbsRequestReasonMaxLength = 240;

Future<String?> showSbsRequestReasonDialog(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Solicitar acesso remoto'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informe o motivo para ajudar a pessoa no outro computador a decidir. '
              'O texto não verifica sua identidade.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              minLines: 2,
              maxLines: 3,
              maxLength: sbsRequestReasonMaxLength,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(
                labelText: 'Motivo do atendimento',
                hintText: 'Ex.: configurar a impressora do setor',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(''),
          child: const Text('Continuar sem motivo'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(dialogContext).pop(controller.text.trim()),
          child: const Text('Enviar pedido'),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}

String sbsRequestApprovalLoginMethod(String reason) {
  final trimmed = reason.trim();
  if (trimmed.isEmpty) return 'request-approval';
  final encoded = base64Url.encode(utf8.encode(trimmed)).replaceAll('=', '');
  return 'request-approval:$encoded';
}
