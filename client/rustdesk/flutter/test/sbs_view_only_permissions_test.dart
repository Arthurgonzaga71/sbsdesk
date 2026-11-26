import 'package:flutter_hbb/desktop/models/sbs_view_only_permissions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('view-only disables enabled supported permissions on Windows', () {
    expect(
      sbsViewOnlyPermissionsToDisable(
        cameraSession: false,
        windows: true,
        privacyModeSupported: true,
        enabledPermissions: const {
          'keyboard': true,
          'clipboard': true,
          'audio': false,
          'file': true,
          'restart': false,
          'recording': true,
          'block_input': true,
          'privacy_mode': true,
          'unrecognized': true,
        },
      ),
      {
        'keyboard',
        'clipboard',
        'file',
        'recording',
        'block_input',
        'privacy_mode',
      },
    );
  });

  test('view-only omits unsupported platform permissions', () {
    expect(
      sbsViewOnlyPermissionsToDisable(
        cameraSession: false,
        windows: false,
        privacyModeSupported: false,
        enabledPermissions: const {
          'keyboard': true,
          'block_input': true,
          'privacy_mode': true,
        },
      ),
      {'keyboard'},
    );
  });

  test('camera approval changes only camera session permissions', () {
    expect(
      sbsViewOnlyPermissionsToDisable(
        cameraSession: true,
        windows: true,
        privacyModeSupported: true,
        enabledPermissions: const {
          'audio': true,
          'recording': true,
          'keyboard': true,
          'file': true,
        },
      ),
      {'audio', 'recording'},
    );
  });
}
