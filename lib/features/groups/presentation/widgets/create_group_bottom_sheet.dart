import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/models/group_expense_model.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/antigravity_spring_button.dart';
import '../../../../core/widgets/glass_container.dart';
import '../providers/group_providers.dart';

/// Opens a clean bottom sheet to create a group, trip, celebration, or function.
Future<void> showCreateGroupBottomSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const CreateGroupBottomSheet(),
  );
}

class CreateGroupBottomSheet extends ConsumerStatefulWidget {
  const CreateGroupBottomSheet({super.key});

  @override
  ConsumerState<CreateGroupBottomSheet> createState() =>
      _CreateGroupBottomSheetState();
}

class _CreateGroupBottomSheetState
    extends ConsumerState<CreateGroupBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _destinationController = TextEditingController();
  final _budgetController = TextEditingController();
  final _memberController = TextEditingController();

  EventCategory _eventCategory = EventCategory.tripTravel;
  final List<String> _members = ['You'];
  String? _memberError;

  @override
  void dispose() {
    _nameController.dispose();
    _destinationController.dispose();
    _budgetController.dispose();
    _memberController.dispose();
    super.dispose();
  }

  void _addMember() {
    final name = _memberController.text.trim();
    if (name.isEmpty) return;

    if (_members.any((m) => m.toLowerCase() == name.toLowerCase())) {
      setState(() => _memberError = 'Member already added');
      return;
    }

    setState(() {
      _members.add(name);
      _memberController.clear();
      _memberError = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_members.length < 2) {
      setState(() => _memberError = 'Add at least 2 members to split expenses');
      return;
    }

    final budget = double.tryParse(_budgetController.text.trim());
    await ref.read(groupListProvider.notifier).createGroup(
          name: _nameController.text,
          members: _members,
          eventCategory: _eventCategory,
          destination: _destinationController.text,
          budget: budget,
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: GlassContainer(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppConstants.sheetBorderRadius),
        ),
        tintColor: theme.colorScheme.surface.withValues(alpha: 0.96),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: context.appTheme.mutedText.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Text(
                  'Create Group / Trip',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: EventCategory.values.map((cat) {
                    return ChoiceChip(
                      avatar: Icon(cat.icon, size: 16),
                      label: Text(cat.label),
                      selected: _eventCategory == cat,
                      onSelected: (_) => setState(() => _eventCategory = cat),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Group / Event Name',
                    hintText: 'e.g., Goa Trip, Wedding, Roommates',
                    prefixIcon: Icon(_eventCategory.icon),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a group name';
                    }
                    return null;
                  },
                ),
                if (_eventCategory != EventCategory.general) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _destinationController,
                          decoration: const InputDecoration(
                            labelText: 'Place (optional)',
                            hintText: 'e.g., Goa',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _budgetController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d{0,2}'),
                            ),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Budget',
                            prefixText: '${AppConstants.currencySymbol} ',
                            hintText: '0.00',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _memberController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addMember(),
                        decoration: InputDecoration(
                          labelText: 'Add Member',
                          hintText: 'Enter member name',
                          errorText: _memberError,
                          prefixIcon:
                              const Icon(Icons.person_add_alt_1_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _addMember,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Add'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _members.map((member) {
                    return Chip(
                      label: Text(member),
                      deleteIcon: _members.length > 1
                          ? const Icon(Icons.close_rounded, size: 16)
                          : null,
                      onDeleted: _members.length > 1
                          ? () => setState(() => _members.remove(member))
                          : null,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                AntigravitySpringButton(
                  onTap: _submit,
                  child: Container(
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: theme.colorScheme.primary,
                    ),
                    child: Text(
                      'Create Group',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
