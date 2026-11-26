/// Returns optional permissions to revoke before accepting a view-only session.
///
/// Camera sessions have a smaller permission set. Unsupported Windows input
/// blocking and privacy-mode permissions are never sent to the native client.
Set<String> sbsViewOnlyPermissionsToDisable({
  required bool cameraSession,
  required bool windows,
  required bool privacyModeSupported,
  required Map<String, bool> enabledPermissions,
}) {
  final supportedPermissions = cameraSession
      ? const {'audio', 'recording'}
      : {
          'keyboard',
          'clipboard',
          'audio',
          'file',
          'restart',
          'recording',
          if (windows) 'block_input',
          if (privacyModeSupported) 'privacy_mode',
        };
  return {
    for (final permission in supportedPermissions)
      if (enabledPermissions[permission] == true) permission,
  };
}
