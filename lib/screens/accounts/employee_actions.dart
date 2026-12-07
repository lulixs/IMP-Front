import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../models/employee_account.dart';
import 'employee_dialog.dart';

/// Opens the "Add employee" popup and sends `POST /api/employees` (IMP-Back docs/api/accounts.md).
/// Returns the employee the server made, or null if the popup was cancelled. Confirm PIN is checked in the popup
/// and is not sent. If the server says no (a name already taken), the popup stays open with the sentence.
Future<EmployeeAccount?> showAddEmployee(BuildContext context, ApiClient api, {required String screen}) {
  return showEmployeeDialog<EmployeeAccount>(
    context,
    title: 'Add employee',
    confirmLabel: 'Add employee',
    pinRequired: true,
    onSubmit: (name, pin) async {
      final json = await api.post('/api/employees', screen: screen, body: {'name': name, 'pin': pin});
      try {
        return EmployeeAccount.fromJson(json as Map<String, dynamic>);
      } catch (e) {
        // The server answered 201, so the employee exists. Saying so keeps the Master from adding them twice.
        debugPrint('New employee reply could not be read: $e');
        throw ApiException(
          'The employee was added, but their details could not be read. Check the list before adding them again.',
          screen: screen,
        );
      }
    },
  );
}

/// Opens the Edit popup with the employee's name and sends `PUT /api/employees/{id}`. Both PIN boxes blank
/// sends a null PIN, which keeps the current one. Returns the saved employee, or null if the popup was cancelled.
Future<EmployeeAccount?> showEditEmployee(
  BuildContext context,
  ApiClient api,
  EmployeeAccount employee, {
  required String screen,
}) {
  return showEmployeeDialog<EmployeeAccount>(
    context,
    title: 'Edit employee',
    confirmLabel: 'Save changes',
    pinRequired: false,
    initialName: employee.name,
    onSubmit: (name, pin) async {
      // The server needs the name even when it hasn't changed. A null pin keeps the PIN.
      final json = await api.put('/api/employees/${employee.id}', screen: screen, body: {'name': name, 'pin': pin});
      try {
        return EmployeeAccount.fromJson(json as Map<String, dynamic>);
      } catch (e) {
        // The server answered 200, so the change is saved.
        debugPrint('Edited employee reply could not be read: $e');
        throw ApiException(
          'The changes were saved, but the employee\'s details could not be read. Reload the list to check.',
          screen: screen,
        );
      }
    },
  );
}
