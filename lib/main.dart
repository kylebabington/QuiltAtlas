// ===============================
// Kyle's Quilt Planner - v1.1
// ===============================
//
// Now includes whole-quilt yardage:
//
//   - Block unit yardage (per fabric):
//       * squares (background & main)
//       * rectangles (main, if any)
//       * HSTs (main, if any)
//
//   - Whole quilt extras:
//       * borders (main fabric)
//       * binding (main fabric)
//       * backing (separate backing fabric)
//
// All assumptions are shown in the UI so a quilter can sanity-check.
//
// v1.1: Added Hive for local data persistence.
// ===============================

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'block_templates.dart';
import 'models/project_model.dart';
import 'yardage_engine.dart';

// ------------------------------------------------------------
// FabricSwatch: a named color the user can pick for fabrics.
// ------------------------------------------------------------
class FabricSwatch {
  final String id; // simple ID like 'white', 'navy', etc.
  final String label; // nice label for the dropdown
  final Color color; // actual Flutter Color

  const FabricSwatch({
    required this.id,
    required this.label,
    required this.color,
  });
}

// ------------------------------------------------------------
// Preloaded palette (~30 colors).
// These cover neutrals + a rainbow of brights.
// ------------------------------------------------------------
const List<FabricSwatch> kFabricSwatches = [
  FabricSwatch(id: 'white', label: 'White', color: Colors.white),
  FabricSwatch(id: 'snow', label: 'Off White', color: Color(0xFFFDF6E3)),
  FabricSwatch(id: 'ivory', label: 'Ivory', color: Color(0xFFF8EFD4)),
  FabricSwatch(id: 'lt_grey', label: 'Light Grey', color: Color(0xFFDDDDDD)),
  FabricSwatch(id: 'med_grey', label: 'Medium Grey', color: Color(0xFFAAAAAA)),
  FabricSwatch(id: 'charcoal', label: 'Charcoal', color: Color(0xFF444444)),
  FabricSwatch(id: 'black', label: 'Black', color: Colors.black),

  FabricSwatch(id: 'soft_pink', label: 'Soft Pink', color: Color(0xFFF8BBD0)),
  FabricSwatch(id: 'pink', label: 'Pink', color: Colors.pink),
  FabricSwatch(id: 'red', label: 'Red', color: Colors.red),
  FabricSwatch(id: 'crimson', label: 'Crimson', color: Color(0xFFB71C1C)),

  FabricSwatch(id: 'peach', label: 'Peach', color: Color(0xFFFFCCBC)),
  FabricSwatch(id: 'orange', label: 'Orange', color: Colors.orange),
  FabricSwatch(id: 'amber', label: 'Amber', color: Colors.amber),

  FabricSwatch(
    id: 'lt_yellow',
    label: 'Light Yellow',
    color: Color(0xFFFFF9C4),
  ),
  FabricSwatch(id: 'yellow', label: 'Yellow', color: Colors.yellow),
  FabricSwatch(id: 'gold', label: 'Gold', color: Color(0xFFF9A825)),

  FabricSwatch(id: 'lt_green', label: 'Light Green', color: Color(0xFFC8E6C9)),
  FabricSwatch(id: 'green', label: 'Green', color: Colors.green),
  FabricSwatch(id: 'forest', label: 'Forest Green', color: Color(0xFF1B5E20)),

  FabricSwatch(id: 'mint', label: 'Mint', color: Color(0xFFB2DFDB)),
  FabricSwatch(id: 'teal', label: 'Teal', color: Colors.teal),
  FabricSwatch(id: 'dark_teal', label: 'Dark Teal', color: Color(0xFF004D40)),

  FabricSwatch(id: 'lt_blue', label: 'Light Blue', color: Color(0xFFBBDEFB)),
  FabricSwatch(id: 'blue', label: 'Blue', color: Colors.blue),
  FabricSwatch(id: 'navy', label: 'Navy', color: Color(0xFF0D47A1)),

  FabricSwatch(
    id: 'lt_purple',
    label: 'Light Purple',
    color: Color(0xFFE1BEE7),
  ),
  FabricSwatch(id: 'purple', label: 'Purple', color: Colors.purple),
  FabricSwatch(id: 'plum', label: 'Plum', color: Color(0xFF4A148C)),

  FabricSwatch(id: 'lt_brown', label: 'Light Brown', color: Color(0xFFD7CCC8)),
  FabricSwatch(id: 'brown', label: 'Brown', color: Colors.brown),
  FabricSwatch(id: 'chocolate', label: 'Chocolate', color: Color(0xFF4E342E)),
];

// ------------------------------------------------------------
// 1. APP ENTRY POINT
// ------------------------------------------------------------

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive for Flutter
  await Hive.initFlutter();

  // Register Hive adapters
  Hive.registerAdapter(ProjectModelAdapter());
  Hive.registerAdapter(FabricModelAdapter());
  Hive.registerAdapter(UnitFabricAssignmentAdapter());
  Hive.registerAdapter(BlockSplitAdapter());
  Hive.registerAdapter(SquareLayoutTypeAdapter());
  Hive.registerAdapter(QuiltSquareAdapter());
  Hive.registerAdapter(BlockSquaresAdapter());

  // Open the projects box
  await Hive.openBox<ProjectModel>('projects');

  runApp(const QuiltApp());
}

// ------------------------------------------------------------
// 2. ROOT APP WIDGET
// ------------------------------------------------------------

class QuiltApp extends StatelessWidget {
  const QuiltApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quilt Planner',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const ProjectsListScreen(),
    );
  }
}

// ------------------------------------------------------------
// 3. DATA MODEL (Project)
// ------------------------------------------------------------
// ProjectModel is now defined in lib/models/project_model.dart
// and uses Hive for persistence.

// ------------------------------------------------------------
// 4. PROJECTS LIST SCREEN
// ------------------------------------------------------------

class ProjectsListScreen extends StatefulWidget {
  const ProjectsListScreen({super.key});

  @override
  State<ProjectsListScreen> createState() => _ProjectsListScreenState();
}

class _ProjectsListScreenState extends State<ProjectsListScreen> {
  late Box<ProjectModel> _projectsBox;
  bool _isEditMode = false;
  final Set<int> _selectedIndices = {};

  @override
  void initState() {
    super.initState();
    _projectsBox = Hive.box<ProjectModel>('projects');
  }

  void _toggleEditMode() {
    setState(() {
      _isEditMode = !_isEditMode;
      if (!_isEditMode) {
        _selectedIndices.clear();
      }
    });
  }

  void _toggleSelection(int index) {
    setState(() {
      if (_selectedIndices.contains(index)) {
        _selectedIndices.remove(index);
      } else {
        _selectedIndices.add(index);
      }
    });
  }

  void _selectAll() {
    setState(() {
      _selectedIndices.clear();
      for (int i = 0; i < _projectsBox.length; i++) {
        _selectedIndices.add(i);
      }
    });
  }

  void _deselectAll() {
    setState(() {
      _selectedIndices.clear();
    });
  }

  void _deleteSelected() {
    if (_selectedIndices.isEmpty) return;

    final count = _selectedIndices.length;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete $count Project${count > 1 ? 's' : ''}?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              // Delete in reverse order to preserve indices
              final sortedIndices = _selectedIndices.toList()
                ..sort((a, b) => b.compareTo(a));
              for (final index in sortedIndices) {
                _projectsBox.deleteAt(index);
              }
              Navigator.pop(ctx);
              setState(() {
                _selectedIndices.clear();
                _isEditMode = false;
              });
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _deleteProject(int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Project?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _projectsBox.deleteAt(index);
              Navigator.pop(ctx);
              setState(() {});
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode
            ? '${_selectedIndices.length} Selected'
            : 'My Quilt Projects'),
        leading: _isEditMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _toggleEditMode,
              )
            : null,
        actions: [
          if (_isEditMode) ...[
            // Select all / Deselect all
            IconButton(
              icon: Icon(
                _selectedIndices.length == _projectsBox.length
                    ? Icons.deselect
                    : Icons.select_all,
              ),
              tooltip: _selectedIndices.length == _projectsBox.length
                  ? 'Deselect All'
                  : 'Select All',
              onPressed: _selectedIndices.length == _projectsBox.length
                  ? _deselectAll
                  : _selectAll,
            ),
            // Delete button
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Delete Selected',
              onPressed: _selectedIndices.isEmpty ? null : _deleteSelected,
            ),
          ] else ...[
            // Edit mode toggle (only show if there are projects)
            if (_projectsBox.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Edit',
                onPressed: _toggleEditMode,
              ),
          ],
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: _projectsBox.listenable(),
        builder: (context, Box<ProjectModel> box, _) {
          if (box.isEmpty) {
            // Exit edit mode if all projects were deleted
            if (_isEditMode) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                setState(() {
                  _isEditMode = false;
                  _selectedIndices.clear();
                });
              });
            }
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.grid_view, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No projects yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tap + to create your first quilt!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: box.length,
            itemBuilder: (context, index) {
              final project = box.getAt(index)!;
              final isSelected = _selectedIndices.contains(index);

              // In edit mode, show checkboxes instead of dismissible
              if (_isEditMode) {
                return ListTile(
                  leading: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: isSelected,
                        onChanged: (_) => _toggleSelection(index),
                      ),
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: CustomPaint(
                          painter: BlockPreviewPainter(
                            block: project.block,
                            backgroundColor: project.backgroundColor,
                            mainColor: project.mainColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  title: Text(project.name),
                  subtitle: Text(
                    '${project.blockName} • '
                    '${project.rows} × ${project.cols} • '
                    '${project.blockSizeIn}" blocks',
                  ),
                  selected: isSelected,
                  onTap: () => _toggleSelection(index),
                );
              }

              // Normal mode with swipe to delete
              return Dismissible(
                key: Key(project.key.toString()),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 16),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (_) async {
                  _deleteProject(index);
                  return false; // We handle deletion in the dialog
                },
                child: ListTile(
                  leading: SizedBox(
                    width: 40,
                    height: 40,
                    child: CustomPaint(
                      painter: BlockPreviewPainter(
                        block: project.block,
                        backgroundColor: project.backgroundColor,
                        mainColor: project.mainColor,
                      ),
                    ),
                  ),
                  title: Text(project.name),
                  subtitle: Text(
                    '${project.blockName} • '
                    '${project.rows} × ${project.cols} • '
                    '${project.blockSizeIn}" blocks',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ResultsScreen(
                          project: project,
                          projectIndex: index,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      // Hide FAB in edit mode
      floatingActionButton: _isEditMode
          ? null
          : FloatingActionButton.extended(
              label: const Text('New Project'),
              icon: const Icon(Icons.add),
              onPressed: () async {
                final newProject = await Navigator.push<ProjectModel?>(
                  context,
                  MaterialPageRoute(builder: (_) => const PlannerScreen()),
                );

                if (newProject != null) {
                  _projectsBox.add(newProject);
                  // No need to setState - ValueListenableBuilder handles it
                }
              },
            ),
    );
  }
}

// ------------------------------------------------------------
// 5. PLANNER SCREEN
// ------------------------------------------------------------
class PlannerScreen extends StatefulWidget {
  /// Optional: existing project to edit. If null, creates a new project.
  final ProjectModel? existingProject;
  /// Optional: index in the Hive box for updating existing project
  final int? projectIndex;

  const PlannerScreen({super.key, this.existingProject, this.projectIndex});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

/// Helper class to manage a fabric in the planner UI.
class _FabricEntry {
  TextEditingController nameController;
  FabricSwatch swatch;

  _FabricEntry({required String name, required this.swatch})
      : nameController = TextEditingController(text: name);

  void dispose() {
    nameController.dispose();
  }
}

class _PlannerScreenState extends State<PlannerScreen> {
  // Available block templates.
  final List<BlockTemplate> _blockOptions = blockTemplates;

  // Basic project fields
  late TextEditingController _nameController;
  late TextEditingController _blockSizeController;
  late TextEditingController _rowsController;
  late TextEditingController _colsController;

  // Whole-quilt options
  late TextEditingController _borderWidthController;
  late TextEditingController _bindingWidthController;
  late TextEditingController _backingExtraController;

  // Selected block pattern
  late BlockTemplate _selectedBlock;

  // Dynamic fabric list
  final List<_FabricEntry> _fabrics = [];

  // Unit-to-fabric assignments: key = "unitType_index", value = fabric index
  final Map<String, int> _unitAssignments = {};

  // Block unit splits: key = "row_col_unitKey", value = how that unit at that block is split
  final Map<String, BlockSplit> _blockUnitSplits = {};
  
  // NEW: QuiltSquare-based state for each block position
  // Key = "row_col", value = list of customized squares for that block
  final Map<String, List<QuiltSquare>> _blockSquares = {};
  
  // Currently selected block position for editing
  int _selectedBlockRow = 0;
  int _selectedBlockCol = 0;

  // Border and binding fabric indices
  int _borderFabricIndex = 0;
  int _bindingFabricIndex = 0;

  // Whether we're editing an existing project
  bool get _isEditing => widget.existingProject != null;

  @override
  void initState() {
    super.initState();
    
    final existing = widget.existingProject;
    
    if (existing != null) {
      // Load from existing project
      _nameController = TextEditingController(text: existing.name);
      _blockSizeController = TextEditingController(text: existing.blockSizeIn.toString());
      _rowsController = TextEditingController(text: existing.rows.toString());
      _colsController = TextEditingController(text: existing.cols.toString());
      _borderWidthController = TextEditingController(text: existing.borderWidthIn.toString());
      _bindingWidthController = TextEditingController(text: existing.bindingStripWidthIn.toString());
      _backingExtraController = TextEditingController(text: existing.backingExtraIn.toString());
      
      // Find the block template by ID
      _selectedBlock = _blockOptions.firstWhere(
        (b) => b.id == existing.blockId,
        orElse: () => _blockOptions.first,
      );
      
      // Load fabrics
      final fabricList = existing.fabricList;
      for (final fabric in fabricList) {
        // Find matching swatch by color or use first
        final swatch = kFabricSwatches.firstWhere(
          (s) => s.color.value == fabric.color.value,
          orElse: () => kFabricSwatches.first,
        );
        _fabrics.add(_FabricEntry(name: fabric.name, swatch: swatch));
      }
      
      // Load unit assignments
      if (existing.unitAssignments != null) {
        for (final assignment in existing.unitAssignments!) {
          _unitAssignments[assignment.unitKey] = assignment.fabricIndex;
        }
      } else {
        // Fallback: initialize defaults
        _initializeUnitAssignments();
      }
      
      // Load border/binding fabric indices
      _borderFabricIndex = existing.borderFabricIndex ?? 0;
      _bindingFabricIndex = existing.bindingFabricIndex ?? 0;
      
      // Load block unit splits
      if (existing.unitCustomizations != null) {
        for (final split in existing.unitCustomizations!) {
          _blockUnitSplits[split.key] = split;
        }
      }
      
    } else {
      // New project defaults
      _nameController = TextEditingController(text: 'My Quilt');
      _blockSizeController = TextEditingController(text: '10');
      _rowsController = TextEditingController(text: '4');
      _colsController = TextEditingController(text: '5');
      _borderWidthController = TextEditingController(text: '3');
      _bindingWidthController = TextEditingController(text: '2.5');
      _backingExtraController = TextEditingController(text: '4');
      
      _selectedBlock = _blockOptions.first;

      // Start with two default fabrics
      _fabrics.add(_FabricEntry(
        name: 'Background',
        swatch: kFabricSwatches.firstWhere(
          (s) => s.id == 'lt_grey',
          orElse: () => kFabricSwatches.first,
        ),
      ));
      _fabrics.add(_FabricEntry(
        name: 'Main',
        swatch: kFabricSwatches.firstWhere(
          (s) => s.id == 'teal',
          orElse: () => kFabricSwatches.first,
        ),
      ));

      // Initialize default unit assignments based on block template
      _initializeUnitAssignments();
    }
  }

  void _initializeUnitAssignments() {
    _unitAssignments.clear();
    
    // Build expanded units first to get the keys
    final expanded = _getExpandedUnits();
    
    // Apply block-specific logical defaults
    switch (_selectedBlock.id) {
      case 'nine_patch':
        // Traditional alternating pattern:
        // [0][1][0]
        // [1][0][1]
        // [0][1][0]
        for (final unit in expanded) {
          if (unit['type'] == 'square') {
            final localIdx = unit['localIndex'] as int;
            // Odd positions (1,3,5,7,9) → fabric 0, even (2,4,6,8) → fabric 1
            _unitAssignments[unit['key'] as String] = localIdx.isOdd ? 0 : 1;
          }
        }
        break;
        
      case 'four_patch':
        // Diagonal pattern:
        // [0][1]
        // [1][0]
        for (final unit in expanded) {
          if (unit['type'] == 'square') {
            final localIdx = unit['localIndex'] as int;
            // 1,4 → fabric 0; 2,3 → fabric 1
            _unitAssignments[unit['key'] as String] = (localIdx == 1 || localIdx == 4) ? 0 : 1;
          }
        }
        break;
        
      case 'churn_dash':
        // Center bg, HST corners show main triangles, rectangles are main
        for (final unit in expanded) {
          final type = unit['type'] as String;
          final localIdx = unit['localIndex'] as int;
          final key = unit['key'] as String;
          if (type == 'square') {
            _unitAssignments[key] = 0; // Center is background
          } else if (type == 'hst') {
            // First 4 HSTs are main color, next 4 are background
            _unitAssignments[key] = localIdx <= 4 ? 1 : 0;
          } else if (type == 'rectangle') {
            // First 4 rectangles main, next 4 background
            _unitAssignments[key] = localIdx <= 4 ? 1 : 0;
          }
        }
        break;
        
      case 'ohio_star':
        // Center main, corners background, star points main, behind points background
        for (final unit in expanded) {
          final type = unit['type'] as String;
          final localIdx = unit['localIndex'] as int;
          final key = unit['key'] as String;
          if (type == 'square') {
            // S1 is center (main), S2-S5 are corners (background)
            _unitAssignments[key] = localIdx == 1 ? 1 : 0;
          } else if (type == 'qst') {
            // Q1-4 are star points (main), Q5-8 are behind (background)
            _unitAssignments[key] = localIdx <= 4 ? 1 : 0;
          }
        }
        break;
        
      case 'pinwheel':
        // Spinning pattern - main triangles spin, background fills
        for (final unit in expanded) {
          if (unit['type'] == 'hst') {
            final localIdx = unit['localIndex'] as int;
            // H1-4 main, H5-8 background
            _unitAssignments[unit['key'] as String] = localIdx <= 4 ? 1 : 0;
          }
        }
        break;
        
      case 'rail_fence':
        // Alternating rails
        for (final unit in expanded) {
          if (unit['type'] == 'rectangle') {
            final localIdx = unit['localIndex'] as int;
            // Alternate: 1,3,5... → fabric 0; 2,4,6... → fabric 1
            _unitAssignments[unit['key'] as String] = localIdx.isOdd ? 0 : 1;
          }
        }
        break;
        
      case 'log_cabin':
        // Traditional: center main, logs alternate around
        for (final unit in expanded) {
          final type = unit['type'] as String;
          final localIdx = unit['localIndex'] as int;
          final key = unit['key'] as String;
          if (type == 'square') {
            _unitAssignments[key] = 1; // Center is main/accent
          } else if (type == 'rectangle') {
            // Logs alternate in pairs: 1-2 one color, 3-4 another, etc.
            final pairNum = ((localIdx - 1) ~/ 2);
            _unitAssignments[key] = pairNum.isEven ? 0 : 1;
          }
        }
        break;
        
      case 'flying_geese':
        // Geese rectangles are main color, corner HSTs are background
        for (final unit in expanded) {
          final type = unit['type'] as String;
          _unitAssignments[unit['key'] as String] = type == 'rectangle' ? 1 : 0;
        }
        break;
        
      case 'sawtooth_star':
        // Similar to Ohio Star
        for (final unit in expanded) {
          final type = unit['type'] as String;
          final localIdx = unit['localIndex'] as int;
          final key = unit['key'] as String;
          if (type == 'square') {
            // S1 center (main), S2-5 corners (background)
            _unitAssignments[key] = localIdx == 1 ? 1 : 0;
          } else if (type == 'hst') {
            _unitAssignments[key] = 1; // Star points are main
          }
        }
        break;
        
      case 'snowball':
        // Main center, corner triangles background
        for (final unit in expanded) {
          final type = unit['type'] as String;
          _unitAssignments[unit['key'] as String] = type == 'square' ? 1 : 0;
        }
        break;
        
      case 'hourglass':
        // Main hourglass shape, background fills corners
        for (final unit in expanded) {
          if (unit['type'] == 'qst') {
            final localIdx = unit['localIndex'] as int;
            // Q1-2 main, Q3-4 background
            _unitAssignments[unit['key'] as String] = localIdx <= 2 ? 1 : 0;
          }
        }
        break;
        
      default:
        // Fallback: use template's fabricId
        for (final unit in expanded) {
          final defaultFabric = unit['defaultFabric'] as int;
          _unitAssignments[unit['key'] as String] = defaultFabric;
        }
    }
  }

  void _addFabric() {
    setState(() {
      // Pick a color that hasn't been used yet
      FabricSwatch swatch = kFabricSwatches[_fabrics.length % kFabricSwatches.length];
      _fabrics.add(_FabricEntry(
        name: 'Fabric ${_fabrics.length + 1}',
        swatch: swatch,
      ));
    });
  }

  void _removeFabric(int index) {
    if (_fabrics.length <= 2) return; // Keep at least 2 fabrics

    setState(() {
      _fabrics[index].dispose();
      _fabrics.removeAt(index);

      // Update assignments that referenced the removed fabric
      _unitAssignments.updateAll((key, value) {
        if (value == index) return 0; // Reset to first fabric
        if (value > index) return value - 1; // Shift down
        return value;
      });

      // Update border/binding indices
      if (_borderFabricIndex >= _fabrics.length) {
        _borderFabricIndex = 0;
      }
      if (_bindingFabricIndex >= _fabrics.length) {
        _bindingFabricIndex = 0;
      }
    });
  }

  /// Show dialog to split a unit within the currently selected block
  void _showUnitSplitDialog(String unitKey, String unitLabel) {
    final rows = int.tryParse(_rowsController.text) ?? 4;
    final cols = int.tryParse(_colsController.text) ?? 5;
    
    // Get existing split for this unit at the selected block position
    final key = '${_selectedBlockRow}_${_selectedBlockCol}_$unitKey';
    final existing = _blockUnitSplits[key];
    final currentSplit = existing?.splitType ?? 'normal';
    final currentRotation = existing?.rotation ?? 0;
    
    showDialog(
      context: context,
      builder: (context) {
        String selectedSplit = currentSplit;
        List<int> fabrics = existing?.fabricIndices?.toList() ?? [];
        int rotation = currentRotation;
        bool applyToAll = false;
        
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final partCount = _getPartCount(selectedSplit);
            
            // Ensure fabrics has the right number of entries
            while (fabrics.length < partCount) {
              fabrics.add(fabrics.isEmpty ? 0 : 1);
            }
            
            return AlertDialog(
              title: Text('Customize $unitLabel'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Block: Row ${_selectedBlockRow + 1}, Column ${_selectedBlockCol + 1}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 12),
                    
                    const Text('Display Style:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    
                    RadioListTile<String>(
                      title: const Text('Normal'),
                      subtitle: const Text('Use assigned fabric color'),
                      value: 'normal',
                      groupValue: selectedSplit,
                      onChanged: (value) => setDialogState(() {
                        selectedSplit = value!;
                        fabrics = [];
                        rotation = 0;
                      }),
                    ),
                    RadioListTile<String>(
                      title: const Text('Half-Square Triangle'),
                      subtitle: const Text('Split diagonally into 2 triangles'),
                      value: 'hst',
                      groupValue: selectedSplit,
                      onChanged: (value) => setDialogState(() {
                        selectedSplit = value!;
                        fabrics = [0, 1];
                        rotation = 0;
                      }),
                    ),
                    RadioListTile<String>(
                      title: const Text('Quarter-Square Triangle'),
                      subtitle: const Text('Split into 4 triangles'),
                      value: 'qst',
                      groupValue: selectedSplit,
                      onChanged: (value) => setDialogState(() {
                        selectedSplit = value!;
                        fabrics = [0, 1, 0, 1];
                        rotation = 0;
                      }),
                    ),
                    RadioListTile<String>(
                      title: const Text('Rectangles'),
                      subtitle: const Text('Split into 3 horizontal strips'),
                      value: 'rectangles',
                      groupValue: selectedSplit,
                      onChanged: (value) => setDialogState(() {
                        selectedSplit = value!;
                        fabrics = [0, 1, 0];
                        rotation = 0;
                      }),
                    ),
                    
                    // Rotation options for HST and QST
                    if (selectedSplit == 'hst') ...[
                      const Divider(),
                      const SizedBox(height: 8),
                      const Text('Rotation:', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildRotationOption(
                            rotation: 0,
                            selected: rotation == 0,
                            onTap: () => setDialogState(() => rotation = 0),
                            child: CustomPaint(
                              size: const Size(40, 40),
                              painter: _HSTCellPainter(
                                topLeftColor: _fabrics.isNotEmpty ? _fabrics[fabrics[0].clamp(0, _fabrics.length - 1)].swatch.color : Colors.blue,
                                bottomRightColor: _fabrics.length > 1 ? _fabrics[fabrics[1].clamp(0, _fabrics.length - 1)].swatch.color : Colors.red,
                                flipHorizontal: false,
                                flipVertical: false,
                              ),
                            ),
                          ),
                          _buildRotationOption(
                            rotation: 1,
                            selected: rotation == 1,
                            onTap: () => setDialogState(() => rotation = 1),
                            child: CustomPaint(
                              size: const Size(40, 40),
                              painter: _HSTCellPainter(
                                topLeftColor: _fabrics.length > 1 ? _fabrics[fabrics[1].clamp(0, _fabrics.length - 1)].swatch.color : Colors.red,
                                bottomRightColor: _fabrics.isNotEmpty ? _fabrics[fabrics[0].clamp(0, _fabrics.length - 1)].swatch.color : Colors.blue,
                                flipHorizontal: true,
                                flipVertical: false,
                              ),
                            ),
                          ),
                          _buildRotationOption(
                            rotation: 2,
                            selected: rotation == 2,
                            onTap: () => setDialogState(() => rotation = 2),
                            child: CustomPaint(
                              size: const Size(40, 40),
                              painter: _HSTCellPainter(
                                topLeftColor: _fabrics.length > 1 ? _fabrics[fabrics[1].clamp(0, _fabrics.length - 1)].swatch.color : Colors.red,
                                bottomRightColor: _fabrics.isNotEmpty ? _fabrics[fabrics[0].clamp(0, _fabrics.length - 1)].swatch.color : Colors.blue,
                                flipHorizontal: false,
                                flipVertical: true,
                              ),
                            ),
                          ),
                          _buildRotationOption(
                            rotation: 3,
                            selected: rotation == 3,
                            onTap: () => setDialogState(() => rotation = 3),
                            child: CustomPaint(
                              size: const Size(40, 40),
                              painter: _HSTCellPainter(
                                topLeftColor: _fabrics.isNotEmpty ? _fabrics[fabrics[0].clamp(0, _fabrics.length - 1)].swatch.color : Colors.blue,
                                bottomRightColor: _fabrics.length > 1 ? _fabrics[fabrics[1].clamp(0, _fabrics.length - 1)].swatch.color : Colors.red,
                                flipHorizontal: true,
                                flipVertical: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    
                    if (selectedSplit == 'qst') ...[
                      const Divider(),
                      const SizedBox(height: 8),
                      const Text('Rotation:', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(4, (i) {
                          return _buildRotationOption(
                            rotation: i,
                            selected: rotation == i,
                            onTap: () => setDialogState(() => rotation = i),
                            child: CustomPaint(
                              size: const Size(40, 40),
                              painter: _QSTPreviewPainter(
                                fabrics: fabrics.map((fi) => _fabrics[fi.clamp(0, _fabrics.length - 1)].swatch.color).toList(),
                                rotation: i,
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                    
                    if (selectedSplit != 'normal') ...[
                      const Divider(),
                      const SizedBox(height: 8),
                      const Text('Fabric Colors:', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      ...List.generate(partCount, (i) {
                        final partName = _getPartName(selectedSplit, i, rotation);
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SizedBox(width: 80, child: Text('$partName:')),
                              Expanded(
                                child: DropdownButton<int>(
                                  value: fabrics[i].clamp(0, _fabrics.length - 1),
                                  isExpanded: true,
                                  items: List.generate(_fabrics.length, (fi) {
                                    return DropdownMenuItem(
                                      value: fi,
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 20,
                                            height: 20,
                                            decoration: BoxDecoration(
                                              color: _fabrics[fi].swatch.color,
                                              border: Border.all(color: Colors.black54),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(child: Text(_fabrics[fi].nameController.text, overflow: TextOverflow.ellipsis)),
                                        ],
                                      ),
                                    );
                                  }),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setDialogState(() => fabrics[i] = value);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    
                    const Divider(),
                    CheckboxListTile(
                      title: const Text('Apply to all blocks'),
                      subtitle: const Text('Make this change for every block in the quilt'),
                      value: applyToAll,
                      onChanged: (value) => setDialogState(() => applyToAll = value ?? false),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      if (applyToAll) {
                        // Apply to all block positions
                        for (int r = 0; r < rows; r++) {
                          for (int c = 0; c < cols; c++) {
                            final blockKey = '${r}_${c}_$unitKey';
                            if (selectedSplit == 'normal') {
                              _blockUnitSplits.remove(blockKey);
                            } else {
                              _blockUnitSplits[blockKey] = BlockSplit(
                                row: r,
                                col: c,
                                unitKey: unitKey,
                                splitType: selectedSplit,
                                fabricIndices: List.from(fabrics),
                                rotation: rotation,
                              );
                            }
                          }
                        }
                      } else {
                        // Apply only to selected block
                        if (selectedSplit == 'normal') {
                          _blockUnitSplits.remove(key);
                        } else {
                          _blockUnitSplits[key] = BlockSplit(
                            row: _selectedBlockRow,
                            col: _selectedBlockCol,
                            unitKey: unitKey,
                            splitType: selectedSplit,
                            fabricIndices: fabrics,
                            rotation: rotation,
                          );
                        }
                      }
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );
  }
  
  Widget _buildRotationOption({
    required int rotation,
    required bool selected,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          border: Border.all(
            color: selected ? Colors.blue : Colors.grey,
            width: selected ? 3 : 1,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        padding: const EdgeInsets.all(4),
        child: child,
      ),
    );
  }

  int _getPartCount(String splitType) {
    switch (splitType) {
      case 'hst':
        return 2;
      case 'qst':
        return 4;
      case 'rectangles':
        return 3;
      default:
        return 0;
    }
  }

  String _getPartName(String splitType, int index, [int rotation = 0]) {
    switch (splitType) {
      case 'hst':
        // HST has 2 triangles, rotation changes which corners
        final hstNames = [
          ['Top-Left', 'Bottom-Right'],    // rotation 0: TL-BR diagonal
          ['Top-Right', 'Bottom-Left'],    // rotation 1: TR-BL diagonal
          ['Bottom-Right', 'Top-Left'],    // rotation 2: BR-TL (flipped)
          ['Bottom-Left', 'Top-Right'],    // rotation 3: BL-TR (flipped)
        ];
        return hstNames[rotation % 4][index];
      case 'qst':
        // QST has 4 triangles, rotation shifts which is which
        final qstNames = ['Top', 'Right', 'Bottom', 'Left'];
        return qstNames[(index + rotation) % 4];
      case 'rectangles':
        return ['Top', 'Middle', 'Bottom'][index];
      default:
        return 'Part ${index + 1}';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _blockSizeController.dispose();
    _rowsController.dispose();
    _colsController.dispose();
    _borderWidthController.dispose();
    _bindingWidthController.dispose();
    _backingExtraController.dispose();

    for (final fabric in _fabrics) {
      fabric.dispose();
    }

    super.dispose();
  }

  void _saveAndReturn() {
    final trimmedName = _nameController.text.trim();
    final name = trimmedName.isEmpty ? 'Untitled Quilt' : trimmedName;

    final blockSize = double.tryParse(_blockSizeController.text) ?? 10.0;
    final rows = int.tryParse(_rowsController.text) ?? 4;
    final cols = int.tryParse(_colsController.text) ?? 5;

    final borderWidth = double.tryParse(_borderWidthController.text) ?? 3.0;
    final bindingWidth = double.tryParse(_bindingWidthController.text) ?? 2.5;
    final backingExtra = double.tryParse(_backingExtraController.text) ?? 4.0;

    // Build fabric list
    final fabrics = _fabrics.map((f) {
      final name = f.nameController.text.trim().isEmpty
          ? 'Fabric'
          : f.nameController.text.trim();
      return FabricModel.create(name: name, color: f.swatch.color);
    }).toList();

    // Build unit assignments list
    final assignments = _unitAssignments.entries.map((e) {
      return UnitFabricAssignment(unitKey: e.key, fabricIndex: e.value);
    }).toList();

    // Build block unit splits list
    final blockSplits = _blockUnitSplits.values.toList();

    final project = ProjectModel.create(
      name: name,
      block: _selectedBlock,
      blockSizeIn: blockSize,
      rows: rows,
      cols: cols,
      borderWidthIn: borderWidth,
      bindingStripWidthIn: bindingWidth,
      backingExtraIn: backingExtra,
      fabrics: fabrics,
      unitAssignments: assignments,
      borderFabricIndex: _borderFabricIndex,
      bindingFabricIndex: _bindingFabricIndex,
      unitCustomizations: blockSplits.isNotEmpty ? blockSplits : null,
    );

    Navigator.pop(context, project);
  }

  /// Build a list of "virtual units" for the unit assignment UI.
  /// Each unit in the block template expands to [count] individual entries.
  List<Map<String, dynamic>> _getExpandedUnits() {
    final List<Map<String, dynamic>> expanded = [];
    int globalIndex = 0;

    // Track count per type for proper sequential labeling
    final Map<String, int> typeCounters = {};

    for (final unit in _selectedBlock.units) {
      for (int i = 0; i < unit.count; i++) {
        // Increment the counter for this type
        typeCounters[unit.type] = (typeCounters[unit.type] ?? 0) + 1;
        
        expanded.add({
          'key': '${unit.type}_$globalIndex',
          'type': unit.type,
          'localIndex': typeCounters[unit.type]!, // Sequential within type
          'globalIndex': globalIndex,
          'defaultFabric': unit.fabricId == 'background' ? 0 : 1,
        });
        globalIndex++;
      }
    }
    return expanded;
  }

  String _unitTypeLabel(String type) {
    switch (type) {
      case 'square':
        return 'Square';
      case 'rectangle':
        return 'Rectangle';
      case 'hst':
        return 'HST';
      case 'qst':
        return 'QST';
      default:
        return type;
    }
  }

  /// Get all unit splits for a specific block position
  Map<String, BlockSplit> _getSplitsForBlock(int row, int col) {
    final Map<String, BlockSplit> splits = {};
    final prefix = '${row}_${col}_';
    for (final entry in _blockUnitSplits.entries) {
      if (entry.key.startsWith(prefix)) {
        final unitKey = entry.key.substring(prefix.length);
        splits[unitKey] = entry.value;
      }
    }
    return splits;
  }

  // ============================================================
  // NEW: QuiltSquare-based methods for the SimpleBlockEditor
  // ============================================================
  
  /// Get squares for a specific block position
  List<QuiltSquare> _getSquaresForBlock(int row, int col) {
    final key = '${row}_$col';
    return _blockSquares[key] ?? [];
  }
  
  /// Update a square for a specific block position
  void _updateSquare(int row, int col, QuiltSquare square) {
    final key = '${row}_$col';
    final existing = _blockSquares[key] ?? [];
    final newSquares = existing.where((s) => s.index != square.index).toList();
    newSquares.add(square);
    newSquares.sort((a, b) => a.index.compareTo(b.index));
    _blockSquares[key] = newSquares;
  }
  
  /// Apply a square update to ALL blocks in the quilt
  void _updateSquareForAllBlocks(QuiltSquare square) {
    final rows = int.tryParse(_rowsController.text) ?? 4;
    final cols = int.tryParse(_colsController.text) ?? 5;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        _updateSquare(r, c, square);
      }
    }
  }
  
  /// Show the square customization modal
  void _showSquareModal(int squareIndex) async {
    final rows = int.tryParse(_rowsController.text) ?? 4;
    final cols = int.tryParse(_colsController.text) ?? 5;
    final totalBlocks = rows * cols;
    
    // Get existing square for current block
    final currentSquares = _getSquaresForBlock(_selectedBlockRow, _selectedBlockCol);
    QuiltSquare? existingSquare;
    for (final sq in currentSquares) {
      if (sq.index == squareIndex) {
        existingSquare = sq;
        break;
      }
    }
    
    // Get original unit info (for 9-patch: squareIndex 0-8 maps to squareNum 1-9)
    final expandedUnits = _getExpandedUnits();
    final squareNum = squareIndex + 1; // Convert 0-8 to 1-9
    Map<String, dynamic>? originalUnit;
    for (final unit in expandedUnits) {
      if (unit['type'] == 'square' && unit['localIndex'] == squareNum) {
        originalUnit = unit;
        break;
      }
    }
    
    final originalFabricIndex = originalUnit != null 
        ? (_unitAssignments[originalUnit['key']] ?? 0)
        : 0;
    
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => SquareCustomizationModal(
        initialSquare: existingSquare,
        squareIndex: squareIndex,
        originalFabricIndex: originalFabricIndex,
        fabrics: _fabrics.map((f) => f.swatch.color).toList(),
        fabricNames: _fabrics.map((f) => f.nameController.text).toList(),
        totalBlocks: totalBlocks,
      ),
    );
    
    if (result != null) {
      final square = result['square'] as QuiltSquare?; // null means revert to original
      final applyToAll = result['applyToAll'] as bool;
      
      setState(() {
        if (square == null) {
          // Revert to original - remove customization
          if (applyToAll) {
            for (int r = 0; r < rows; r++) {
              for (int c = 0; c < cols; c++) {
                final key = '${r}_$c';
                final squares = _blockSquares[key];
                if (squares != null) {
                  _blockSquares[key] = squares.where((s) => s.index != squareIndex).toList();
                }
              }
            }
          } else {
            final key = '${_selectedBlockRow}_${_selectedBlockCol}';
            final squares = _blockSquares[key];
            if (squares != null) {
              _blockSquares[key] = squares.where((s) => s.index != squareIndex).toList();
            }
          }
        } else {
          // Apply customization
          if (applyToAll) {
            _updateSquareForAllBlocks(square);
          } else {
            _updateSquare(_selectedBlockRow, _selectedBlockCol, square);
          }
        }
      });
    }
  }

  /// Build a clickable quilt layout preview
  Widget _buildQuiltLayoutPreview() {
    final rows = int.tryParse(_rowsController.text) ?? 4;
    final cols = int.tryParse(_colsController.text) ?? 5;
    final cellSize = 50.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(rows, (row) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(cols, (col) {
            final isSelected = row == _selectedBlockRow && col == _selectedBlockCol;
            final blockSplits = _getSplitsForBlock(row, col);
            final hasCustomizations = blockSplits.isNotEmpty;
            
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedBlockRow = row;
                  _selectedBlockCol = col;
                });
              },
              child: Container(
                width: cellSize,
                height: cellSize,
                margin: const EdgeInsets.all(1),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isSelected 
                        ? Colors.blue 
                        : (hasCustomizations ? Colors.orange : Colors.grey.shade400),
                    width: isSelected ? 3 : (hasCustomizations ? 2 : 1),
                  ),
                ),
                child: _buildBlockWithSplits(
                  row, col, blockSplits, cellSize - (isSelected ? 6 : 4),
                ),
              ),
            );
          }),
        );
      }),
    );
  }

  /// Build a block preview with any unit splits applied
  Widget _buildBlockWithSplits(int row, int col, Map<String, BlockSplit> splits, double size) {
    // Use the new SimpleBlockEditor for consistent rendering
    final squares = _getSquaresForBlock(row, col);
    
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 100,
          height: 100,
          child: SimpleBlockEditor(
            block: _selectedBlock,
            unitAssignments: _unitAssignments,
            expandedUnits: _getExpandedUnits(),
            gridSize: 3,
            squares: squares,
            fabrics: _fabrics.map((f) => f.swatch.color).toList(),
            showLabels: false,
            onSquareTap: null, // Not interactive in quilt layout
          ),
        ),
      ),
    );
  }

  /// Build a preview of a split unit (HST, QST, or rectangles)
  Widget buildSplitUnitPreview(BlockSplit split, double size, List<Color> fabrics) {
    Color getColor(int index) {
      if (index < 0 || index >= fabrics.length) return Colors.grey;
      return fabrics[index];
    }

    switch (split.splitType) {
      case 'hst':
        final c1 = getColor(split.getFabric(0, 0));
        final c2 = getColor(split.getFabric(1, 1));
        return CustomPaint(
          size: Size(size, size),
          painter: _HSTCellPainter(
            topLeftColor: c1,
            bottomRightColor: c2,
            flipHorizontal: false,
            flipVertical: false,
          ),
        );
        
      case 'qst':
        return CustomPaint(
          size: Size(size, size),
          painter: _QSTCustomPainter(
            colors: List.generate(4, (i) => getColor(split.getFabric(i, i % 2))),
          ),
        );
        
      case 'rectangles':
        final stripHeight = size / 3;
        return Column(
          children: List.generate(3, (i) {
            return Container(
              width: size,
              height: stripHeight,
              color: getColor(split.getFabric(i, i % 2)),
            );
          }),
        );
        
      default:
        return Container(color: Colors.grey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expandedUnits = _getExpandedUnits();

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Project' : 'Plan Your Quilt')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // =====================
              // PROJECT NAME
              // =====================
              const Text('Project Name', style: TextStyle(fontWeight: FontWeight.bold)),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(hintText: 'Ohio Star Throw'),
              ),
              const SizedBox(height: 20),

              // =====================
              // BLOCK PATTERN
              // =====================
              const Text('Block Pattern', style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButton<BlockTemplate>(
                value: _selectedBlock,
                isExpanded: true,
                items: _blockOptions.map((template) {
                  return DropdownMenuItem<BlockTemplate>(
                    value: template,
                    child: Text(template.name),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _selectedBlock = value;
                    _initializeUnitAssignments();
                  });
                },
              ),
              const SizedBox(height: 20),

              // =====================
              // QUILT SIZE
              // =====================
              const Text('Quilt Size', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _blockSizeController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Block size (in)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _rowsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Rows',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _colsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Columns',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // =====================
              // FABRICS
              // =====================
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Fabrics', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  TextButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Add Fabric'),
                    onPressed: _addFabric,
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Fabric list
              ...List.generate(_fabrics.length, (index) {
                final fabric = _fabrics[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        // Color indicator
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: fabric.swatch.color,
                            border: Border.all(color: Colors.black26),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Fabric name
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: fabric.nameController,
                            decoration: InputDecoration(
                              labelText: 'Fabric ${index + 1}',
                              isDense: true,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Color picker dropdown
                        Expanded(
                          flex: 2,
                          child: DropdownButton<FabricSwatch>(
                            value: fabric.swatch,
                            isExpanded: true,
                            items: kFabricSwatches.map((swatch) {
                              return DropdownMenuItem<FabricSwatch>(
                                value: swatch,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 16,
                                      height: 16,
                                      margin: const EdgeInsets.only(right: 8),
                                      decoration: BoxDecoration(
                                        color: swatch.color,
                                        border: Border.all(color: Colors.black26),
                                      ),
                                    ),
                                    Flexible(child: Text(swatch.label, overflow: TextOverflow.ellipsis)),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (swatch) {
                              if (swatch == null) return;
                              setState(() => fabric.swatch = swatch);
                            },
                          ),
                        ),

                        // Delete button (only if more than 2 fabrics)
                        if (_fabrics.length > 2)
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _removeFabric(index),
                          ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 24),

              // =====================
              // UNIT ASSIGNMENTS
              // =====================
              const Text('Assign Fabrics to Block Units',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 4),
              const Text(
                'Choose which fabric to use for each piece in your block.',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 12),

              // Group units by type for cleaner display
              ..._buildUnitAssignmentWidgets(expandedUnits),

              const SizedBox(height: 24),

              // =====================
              // BLOCK PREVIEW (Interactive - tap units to split them)
              // =====================
              const Text('Block Preview', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 4),
              Text(
                'Editing Block: Row ${_selectedBlockRow + 1}, Column ${_selectedBlockCol + 1}',
                style: TextStyle(fontSize: 12, color: Colors.blue[700], fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap any square to customize layout & rotation',
                style: TextStyle(color: Colors.grey[600], fontSize: 11),
              ),
              const SizedBox(height: 12),
              
              // NEW: SimpleBlockEditor for 9-patch style editing
              Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 250, maxHeight: 250),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.blue, width: 2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: SimpleBlockEditor(
                    block: _selectedBlock,
                    unitAssignments: _unitAssignments,
                    expandedUnits: expandedUnits,
                    gridSize: 3, // 9-patch = 3x3
                    squares: _getSquaresForBlock(_selectedBlockRow, _selectedBlockCol),
                    fabrics: _fabrics.map((f) => f.swatch.color).toList(),
                    showLabels: true,
                    onSquareTap: _showSquareModal,
                  ),
                ),
              ),
              
              // Show customization count
              if (_blockSquares.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '${_blockSquares.values.fold<int>(0, (sum, list) => sum + list.length)} square(s) customized',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600], fontStyle: FontStyle.italic),
                ),
              ],

              const SizedBox(height: 24),

              // =====================
              // QUILT LAYOUT PREVIEW (Clickable to select block)
              // =====================
              const Text('Quilt Layout', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 4),
              Text(
                'Tap a block to select it for editing above',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              const SizedBox(height: 12),
              Center(
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: SingleChildScrollView(
                    child: _buildQuiltLayoutPreview(),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // =====================
              // BORDERS & BINDING
              // =====================
              const Text('Borders & Finishing', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _borderWidthController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Border width (in)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _borderFabricIndex,
                      decoration: const InputDecoration(
                        labelText: 'Border fabric',
                        border: OutlineInputBorder(),
                      ),
                      items: List.generate(_fabrics.length, (i) {
                        return DropdownMenuItem<int>(
                          value: i,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                margin: const EdgeInsets.only(right: 8),
                                color: _fabrics[i].swatch.color,
                              ),
                              Flexible(
                                child: Text(
                                  _fabrics[i].nameController.text.isEmpty
                                      ? 'Fabric ${i + 1}'
                                      : _fabrics[i].nameController.text,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      onChanged: (v) => setState(() => _borderFabricIndex = v ?? 0),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _bindingWidthController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Binding width (in)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _bindingFabricIndex,
                      decoration: const InputDecoration(
                        labelText: 'Binding fabric',
                        border: OutlineInputBorder(),
                      ),
                      items: List.generate(_fabrics.length, (i) {
                        return DropdownMenuItem<int>(
                          value: i,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                margin: const EdgeInsets.only(right: 8),
                                color: _fabrics[i].swatch.color,
                              ),
                              Flexible(
                                child: Text(
                                  _fabrics[i].nameController.text.isEmpty
                                      ? 'Fabric ${i + 1}'
                                      : _fabrics[i].nameController.text,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      onChanged: (v) => setState(() => _bindingFabricIndex = v ?? 0),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _backingExtraController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Backing extra per side (in)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),

              // =====================
              // SAVE BUTTON
              // =====================
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: Icon(_isEditing ? Icons.check : Icons.save),
                  label: Text(_isEditing ? 'Update Project' : 'Save & Calculate'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: _saveAndReturn,
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  /// Build unit assignment widgets grouped by type.
  List<Widget> _buildUnitAssignmentWidgets(List<Map<String, dynamic>> expandedUnits) {
    // Group by type
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final unit in expandedUnits) {
      final type = unit['type'] as String;
      grouped.putIfAbsent(type, () => []).add(unit);
    }

    final List<Widget> widgets = [];

    grouped.forEach((type, units) {
      // Get the label prefix for this type
      final labelPrefix = _unitLabelPrefix(type);
      
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            '${_unitTypeLabel(type)}s (${units.length})',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      );

      // Show units in a wrap for compact display
      widgets.add(
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: units.map((unit) {
            final key = unit['key'] as String;
            final localIndex = unit['localIndex'] as int;
            final currentFabric = _unitAssignments[key] ?? 0;
            final label = '$labelPrefix$localIndex';

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _fabrics[currentFabric].swatch.color.withOpacity(0.15),
                border: Border.all(color: _fabrics[currentFabric].swatch.color, width: 2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      label,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 6),
                  DropdownButton<int>(
                    value: currentFabric,
                    isDense: true,
                    underline: const SizedBox(),
                    items: List.generate(_fabrics.length, (i) {
                      return DropdownMenuItem<int>(
                        value: i,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: _fabrics[i].swatch.color,
                            border: Border.all(color: Colors.black26),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _unitAssignments[key] = v);
                    },
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      );
    });

    return widgets;
  }

  /// Get the label prefix for a unit type (matches preview labels)
  String _unitLabelPrefix(String type) {
    switch (type) {
      case 'square':
        return 'S';
      case 'rectangle':
        return 'R';
      case 'hst':
        return 'H';
      case 'qst':
        return 'Q';
      default:
        return type[0].toUpperCase();
    }
  }
}

// ------------------------------------------------------------
// Interactive Block Preview Widget with Labels
// ------------------------------------------------------------
class InteractiveBlockPreview extends StatelessWidget {
  final BlockTemplate block;
  final List<Color> fabrics;
  final Map<String, int> unitAssignments;
  final List<Map<String, dynamic>> expandedUnits;
  final bool showLabels;
  final Map<String, BlockSplit>? unitSplits; // Unit-level splits for this block
  final Function(String unitKey, String label)? onUnitTap; // Callback when unit is tapped

  const InteractiveBlockPreview({
    super.key,
    required this.block,
    required this.fabrics,
    required this.unitAssignments,
    required this.expandedUnits,
    this.showLabels = true,
    this.unitSplits,
    this.onUnitTap,
  });

  Color _getColor(int fabricIndex) {
    if (fabricIndex < 0 || fabricIndex >= fabrics.length) {
      return fabrics.isNotEmpty ? fabrics.first : Colors.grey;
    }
    return fabrics[fabricIndex];
  }

  // Get contrasting text color for a background
  Color _getTextColor(Color bg) {
    final luminance = bg.computeLuminance();
    return luminance > 0.5 ? Colors.black87 : Colors.white;
  }

  // Get the label prefix for a unit type
  String _unitLabelPrefix(String type) {
    switch (type) {
      case 'square':
        return 'S';
      case 'rectangle':
        return 'R';
      case 'hst':
        return 'H';
      case 'qst':
        return 'Q';
      default:
        return type[0].toUpperCase();
    }
  }

  // Find unit by global index and type
  Map<String, dynamic>? _findUnit(String type, int typeLocalIndex) {
    for (final unit in expandedUnits) {
      if (unit['type'] == type && unit['localIndex'] == typeLocalIndex) {
        return unit;
      }
    }
    return null;
  }

  // Get key and label for a unit by type and local index
  (String key, String label) _getUnitInfo(String type, int typeLocalIndex) {
    final unit = _findUnit(type, typeLocalIndex);
    if (unit != null) {
      return (unit['key'] as String, '${_unitLabelPrefix(type)}$typeLocalIndex');
    }
    // Fallback
    return ('${type}_0', '${_unitLabelPrefix(type)}$typeLocalIndex');
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Use the smaller of width/height constraints to ensure square aspect ratio
        // If unconstrained (e.g., inside FittedBox), use a default size
        double size;
        if (constraints.biggest.shortestSide.isFinite) {
          size = constraints.biggest.shortestSide;
        } else if (constraints.maxWidth.isFinite) {
          size = constraints.maxWidth;
        } else if (constraints.maxHeight.isFinite) {
          size = constraints.maxHeight;
        } else {
          size = 200.0; // Default fallback for unconstrained layouts
        }
        
        return SizedBox(
          width: size,
          height: size,
          child: ClipRect(
            child: _buildBlockLayout(size),
          ),
        );
      },
    );
  }

  Widget _buildBlockLayout(double size) {
    switch (block.id) {
      case 'nine_patch':
        return _buildNinePatch(size);
      case 'four_patch':
        return _buildFourPatch(size);
      case 'churn_dash':
        return _buildChurnDash(size);
      case 'ohio_star':
        return _buildOhioStar(size);
      case 'pinwheel':
        return _buildPinwheel(size);
      case 'rail_fence':
        return _buildRailFence(size);
      case 'log_cabin':
        return _buildLogCabin(size);
      case 'flying_geese':
        return _buildFlyingGeese(size);
      case 'sawtooth_star':
        return _buildSawtoothStar(size);
      case 'snowball':
        return _buildSnowball(size);
      case 'hourglass':
        return _buildHourglass(size);
      default:
        return _buildGenericGrid(size);
    }
  }

  // Helper to create a labeled unit cell (with optional split rendering)
  Widget _buildUnitCell({
    required String unitKey,
    required String label,
    double? width,
    double? height,
    BoxDecoration? customDecoration,
  }) {
    final cellWidth = width ?? 50.0;
    final cellHeight = height ?? 50.0;
    
    // Check if this unit has a split
    final split = unitSplits?[unitKey];
    final hasSplit = split != null && split.splitType != 'normal';
    
    // Determine if we need to show an indicator border for tap targets
    final isTappable = onUnitTap != null;
    final borderWidth = isTappable ? 2.0 : 0.0;
    final innerWidth = isTappable ? cellWidth - (borderWidth * 2) : cellWidth;
    final innerHeight = isTappable ? cellHeight - (borderWidth * 2) : cellHeight;
    
    Widget innerContent;
    
    if (hasSplit) {
      // Render the split version
      innerContent = _buildSplitUnitContent(split!, innerWidth, innerHeight);
    } else {
      // Render normal unit
      final fabricIndex = unitAssignments[unitKey] ?? 0;
      final color = _getColor(fabricIndex);
      final textColor = _getTextColor(color);

      innerContent = Container(
        width: innerWidth,
        height: innerHeight,
        decoration: customDecoration ?? BoxDecoration(
          color: color,
          border: Border.all(color: Colors.black54, width: 0.5),
        ),
        child: showLabels
            ? Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              )
            : null,
      );
    }
    
    // Wrap in GestureDetector if onUnitTap is provided
    if (isTappable) {
      return GestureDetector(
        onTap: () => onUnitTap!(unitKey, label),
        behavior: HitTestBehavior.opaque, // Ensure tap works on entire area
        child: Container(
          width: cellWidth,
          height: cellHeight,
          decoration: BoxDecoration(
            border: Border.all(
              color: hasSplit ? Colors.orange : Colors.blue.withOpacity(0.3),
              width: borderWidth,
            ),
          ),
          child: innerContent,
        ),
      );
    }
    
    return innerContent;
  }
  
  // Build content for a split unit
  Widget _buildSplitUnitContent(BlockSplit split, double width, double height) {
    final size = width < height ? width : height;
    final rotation = split.rotation;
    
    switch (split.splitType) {
      case 'hst':
        final c1 = _getColor(split.getFabric(0, 0));
        final c2 = _getColor(split.getFabric(1, 1));
        // Rotation: 0=default TL-BR, 1=TR-BL, 2=BR-TL, 3=BL-TR
        final flipH = rotation == 1 || rotation == 3;
        final flipV = rotation == 2 || rotation == 3;
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black54, width: 0.5),
          ),
          child: CustomPaint(
            painter: _HSTCellPainter(
              topLeftColor: flipV ? c2 : c1,
              bottomRightColor: flipV ? c1 : c2,
              flipHorizontal: flipH,
              flipVertical: false,
            ),
          ),
        );
        
      case 'qst':
        // Rotation shifts which fabric appears in which triangle position
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black54, width: 0.5),
          ),
          child: CustomPaint(
            painter: _QSTPreviewPainter(
              fabrics: List.generate(4, (i) => _getColor(split.getFabric(i, i % 2))),
              rotation: rotation,
            ),
          ),
        );
        
      case 'rectangles':
        final stripHeight = height / 3;
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black54, width: 0.5),
          ),
          child: Column(
            children: List.generate(3, (i) {
              return Container(
                width: width,
                height: stripHeight,
                color: _getColor(split.getFabric(i, i % 2)),
              );
            }),
          ),
        );
        
      default:
        final fabricIndex = unitAssignments[split.unitKey] ?? 0;
        return Container(
          width: width,
          height: height,
          color: _getColor(fabricIndex),
        );
    }
  }

  // Helper for HST (half-square triangle) cells with two fabrics
  Widget _buildHSTCellWithFabrics({
    required String unitKey,
    required String label,
    required int fabric1Index,
    required int fabric2Index,
    required double size,
    required String diagonal, // 'tlbr' = top-left to bottom-right, 'trbl' = top-right to bottom-left
  }) {
    final isTappable = onUnitTap != null;
    final borderWidth = isTappable ? 2.0 : 0.0;
    final innerSize = isTappable ? size - (borderWidth * 2) : size;
    
    final color1 = _getColor(fabric1Index);
    final color2 = _getColor(fabric2Index);
    final labelColor = color1.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;

    Widget content = Container(
      width: innerSize,
      height: innerSize,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black54, width: 0.5),
      ),
      child: CustomPaint(
        painter: _HSTCellPainter(
          topLeftColor: diagonal == 'tlbr' ? color1 : color2,
          bottomRightColor: diagonal == 'tlbr' ? color2 : color1,
          flipHorizontal: diagonal == 'trbl',
          flipVertical: false,
        ),
        child: showLabels
            ? Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: labelColor,
                    shadows: [
                      Shadow(color: Colors.black.withOpacity(0.5), blurRadius: 2),
                      Shadow(color: Colors.white.withOpacity(0.5), blurRadius: 2),
                    ],
                  ),
                ),
              )
            : null,
      ),
    );
    
    if (isTappable) {
      return GestureDetector(
        onTap: () => onUnitTap!(unitKey, label),
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.blue.withOpacity(0.3), width: borderWidth),
          ),
          child: content,
        ),
      );
    }
    
    return content;
  }

  // Nine Patch: 3x3 grid of squares (all same type, numbered 1-9)
  Widget _buildNinePatch(double size) {
    final cellSize = size / 3;
    
    // Nine patch layout - squares are numbered sequentially
    // The template has them split as 5 bg + 4 main, but they're all 'square' type
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (row) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (col) {
            final squareNum = row * 3 + col + 1; // 1-9
            final info = _getUnitInfo('square', squareNum);
            return _buildUnitCell(
              unitKey: info.$1,
              label: info.$2,
              width: cellSize,
              height: cellSize,
            );
          }),
        );
      }),
    );
  }

  // Four Patch: 2x2 grid of squares
  Widget _buildFourPatch(double size) {
    final cellSize = size / 2;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(2, (row) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(2, (col) {
            final squareNum = row * 2 + col + 1; // 1-4
            final info = _getUnitInfo('square', squareNum);
            return _buildUnitCell(
              unitKey: info.$1,
              label: info.$2,
              width: cellSize,
              height: cellSize,
            );
          }),
        );
      }),
    );
  }

  // Churn Dash: center square, 4 corner HSTs, 4 rail rectangles
  Widget _buildChurnDash(double size) {
    final cellSize = size / 3;
    
    // Churn dash layout:
    // [HST1] [R1] [HST2]
    // [R2]   [C]  [R3]
    // [HST3] [R4] [HST4]
    
    final center = _getUnitInfo('square', 1);
    // HST 1-4 are the main fabric triangles
    final h1 = _getUnitInfo('hst', 1);
    final h2 = _getUnitInfo('hst', 2);
    final h3 = _getUnitInfo('hst', 3);
    final h4 = _getUnitInfo('hst', 4);
    // HST 5-8 are the background fabric triangles
    final h5 = _getUnitInfo('hst', 5);
    final h6 = _getUnitInfo('hst', 6);
    final h7 = _getUnitInfo('hst', 7);
    final h8 = _getUnitInfo('hst', 8);
    final r1 = _getUnitInfo('rectangle', 1);
    final r2 = _getUnitInfo('rectangle', 2);
    final r3 = _getUnitInfo('rectangle', 3);
    final r4 = _getUnitInfo('rectangle', 4);
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHSTCellWithFabrics(
              unitKey: h1.$1, label: h1.$2, size: cellSize,
              fabric1Index: unitAssignments[h1.$1] ?? 0,
              fabric2Index: unitAssignments[h5.$1] ?? 0,
              diagonal: 'tlbr',
            ),
            _buildUnitCell(unitKey: r1.$1, label: r1.$2, width: cellSize, height: cellSize),
            _buildHSTCellWithFabrics(
              unitKey: h2.$1, label: h2.$2, size: cellSize,
              fabric1Index: unitAssignments[h6.$1] ?? 0,
              fabric2Index: unitAssignments[h2.$1] ?? 0,
              diagonal: 'trbl',
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildUnitCell(unitKey: r2.$1, label: r2.$2, width: cellSize, height: cellSize),
            _buildUnitCell(unitKey: center.$1, label: 'C', width: cellSize, height: cellSize),
            _buildUnitCell(unitKey: r3.$1, label: r3.$2, width: cellSize, height: cellSize),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHSTCellWithFabrics(
              unitKey: h3.$1, label: h3.$2, size: cellSize,
              fabric1Index: unitAssignments[h3.$1] ?? 0,
              fabric2Index: unitAssignments[h7.$1] ?? 0,
              diagonal: 'trbl',
            ),
            _buildUnitCell(unitKey: r4.$1, label: r4.$2, width: cellSize, height: cellSize),
            _buildHSTCellWithFabrics(
              unitKey: h4.$1, label: h4.$2, size: cellSize,
              fabric1Index: unitAssignments[h8.$1] ?? 0,
              fabric2Index: unitAssignments[h4.$1] ?? 0,
              diagonal: 'tlbr',
            ),
          ],
        ),
      ],
    );
  }

  // Ohio Star: center square, 4 corner squares, 4 QST units (each with main + background)
  Widget _buildOhioStar(double size) {
    final cellSize = size / 3;
    
    // Ohio Star layout:
    // [S2] [Q1] [S3]
    // [Q2] [C]  [Q3]
    // [S4] [Q4] [S5]
    
    // Get the actual unit keys from expanded units
    final s1 = _getUnitInfo('square', 1); // center
    final s2 = _getUnitInfo('square', 2);
    final s3 = _getUnitInfo('square', 3);
    final s4 = _getUnitInfo('square', 4);
    final s5 = _getUnitInfo('square', 5);
    // QST 1-4 are the main (star point) fabrics
    final q1 = _getUnitInfo('qst', 1);
    final q2 = _getUnitInfo('qst', 2);
    final q3 = _getUnitInfo('qst', 3);
    final q4 = _getUnitInfo('qst', 4);
    // QST 5-8 are the background fabrics behind the star points
    final q5 = _getUnitInfo('qst', 5);
    final q6 = _getUnitInfo('qst', 6);
    final q7 = _getUnitInfo('qst', 7);
    final q8 = _getUnitInfo('qst', 8);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildUnitCell(unitKey: s2.$1, label: s2.$2, width: cellSize, height: cellSize),
            _buildQSTCell(q1.$1, q1.$2, cellSize, pointing: 'down', bgUnitKey: q5.$1),
            _buildUnitCell(unitKey: s3.$1, label: s3.$2, width: cellSize, height: cellSize),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildQSTCell(q2.$1, q2.$2, cellSize, pointing: 'right', bgUnitKey: q6.$1),
            _buildUnitCell(unitKey: s1.$1, label: 'C', width: cellSize, height: cellSize),
            _buildQSTCell(q3.$1, q3.$2, cellSize, pointing: 'left', bgUnitKey: q7.$1),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildUnitCell(unitKey: s4.$1, label: s4.$2, width: cellSize, height: cellSize),
            _buildQSTCell(q4.$1, q4.$2, cellSize, pointing: 'up', bgUnitKey: q8.$1),
            _buildUnitCell(unitKey: s5.$1, label: s5.$2, width: cellSize, height: cellSize),
          ],
        ),
      ],
    );
  }

  // Pinwheel: 4 HST units arranged in a spinning pattern
  Widget _buildPinwheel(double size) {
    final cellSize = size / 2;
    
    // HST 1-4 are main fabric, 5-8 are background fabric
    final h1 = _getUnitInfo('hst', 1);
    final h2 = _getUnitInfo('hst', 2);
    final h3 = _getUnitInfo('hst', 3);
    final h4 = _getUnitInfo('hst', 4);
    final h5 = _getUnitInfo('hst', 5);
    final h6 = _getUnitInfo('hst', 6);
    final h7 = _getUnitInfo('hst', 7);
    final h8 = _getUnitInfo('hst', 8);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHSTCellWithFabrics(
              unitKey: h1.$1, label: h1.$2, size: cellSize,
              fabric1Index: unitAssignments[h5.$1] ?? 0,
              fabric2Index: unitAssignments[h1.$1] ?? 1,
              diagonal: 'trbl',
            ),
            _buildHSTCellWithFabrics(
              unitKey: h2.$1, label: h2.$2, size: cellSize,
              fabric1Index: unitAssignments[h2.$1] ?? 1,
              fabric2Index: unitAssignments[h6.$1] ?? 0,
              diagonal: 'tlbr',
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHSTCellWithFabrics(
              unitKey: h3.$1, label: h3.$2, size: cellSize,
              fabric1Index: unitAssignments[h3.$1] ?? 1,
              fabric2Index: unitAssignments[h7.$1] ?? 0,
              diagonal: 'trbl',
            ),
            _buildHSTCellWithFabrics(
              unitKey: h4.$1, label: h4.$2, size: cellSize,
              fabric1Index: unitAssignments[h8.$1] ?? 0,
              fabric2Index: unitAssignments[h4.$1] ?? 1,
              diagonal: 'tlbr',
            ),
          ],
        ),
      ],
    );
  }

  // Rail Fence: 3 horizontal rectangles
  Widget _buildRailFence(double size) {
    final cellHeight = size / 3;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final info = _getUnitInfo('rectangle', i + 1);
        return _buildUnitCell(
          unitKey: info.$1,
          label: info.$2,
          width: size,
          height: cellHeight,
        );
      }),
    );
  }

  // Log Cabin: center square with surrounding log strips
  Widget _buildLogCabin(double size) {
    final centerSize = size * 0.25;
    final margin = (size - centerSize) / 2;
    
    final center = _getUnitInfo('square', 1);
    final r1 = _getUnitInfo('rectangle', 1);
    final logsColor = _getColor(unitAssignments[r1.$1] ?? 0);

    return Stack(
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: logsColor,
            border: Border.all(color: Colors.black54, width: 0.5),
          ),
          child: showLabels
              ? Center(
                  child: Text(
                    'Logs',
                    style: TextStyle(fontSize: 10, color: _getTextColor(logsColor)),
                  ),
                )
              : null,
        ),
        Positioned(
          left: margin,
          top: margin,
          child: _buildUnitCell(
            unitKey: center.$1,
            label: 'C',
            width: centerSize,
            height: centerSize,
          ),
        ),
      ],
    );
  }

  // Flying Geese: 4 flying geese units (rectangles with triangle corners)
  Widget _buildFlyingGeese(double size) {
    final cellHeight = size / 4;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(4, (i) {
        final info = _getUnitInfo('rectangle', i + 1);
        return _buildFlyingGooseCell(info.$1, 'G${i + 1}', size, cellHeight);
      }),
    );
  }

  // Sawtooth Star: similar to Ohio Star layout
  Widget _buildSawtoothStar(double size) {
    final cellSize = size / 3;
    
    final s1 = _getUnitInfo('square', 1);
    final s2 = _getUnitInfo('square', 2);
    final s3 = _getUnitInfo('square', 3);
    final s4 = _getUnitInfo('square', 4);
    final s5 = _getUnitInfo('square', 5);
    final h1 = _getUnitInfo('hst', 1);
    final h2 = _getUnitInfo('hst', 2);
    final h3 = _getUnitInfo('hst', 3);
    final h4 = _getUnitInfo('hst', 4);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildUnitCell(unitKey: s2.$1, label: s2.$2, width: cellSize, height: cellSize),
            _buildHSTCellWithFabrics(
              unitKey: h1.$1, label: h1.$2, size: cellSize,
              fabric1Index: unitAssignments[h1.$1] ?? 1,
              fabric2Index: 0,
              diagonal: 'tlbr',
            ),
            _buildUnitCell(unitKey: s3.$1, label: s3.$2, width: cellSize, height: cellSize),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHSTCellWithFabrics(
              unitKey: h2.$1, label: h2.$2, size: cellSize,
              fabric1Index: unitAssignments[h2.$1] ?? 1,
              fabric2Index: 0,
              diagonal: 'trbl',
            ),
            _buildUnitCell(unitKey: s1.$1, label: 'C', width: cellSize, height: cellSize),
            _buildHSTCellWithFabrics(
              unitKey: h3.$1, label: h3.$2, size: cellSize,
              fabric1Index: 0,
              fabric2Index: unitAssignments[h3.$1] ?? 1,
              diagonal: 'trbl',
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildUnitCell(unitKey: s4.$1, label: s4.$2, width: cellSize, height: cellSize),
            _buildHSTCellWithFabrics(
              unitKey: h4.$1, label: h4.$2, size: cellSize,
              fabric1Index: 0,
              fabric2Index: unitAssignments[h4.$1] ?? 1,
              diagonal: 'tlbr',
            ),
            _buildUnitCell(unitKey: s5.$1, label: s5.$2, width: cellSize, height: cellSize),
          ],
        ),
      ],
    );
  }

  // Snowball: square with corner triangles
  Widget _buildSnowball(double size) {
    final s1 = _getUnitInfo('square', 1);
    final h1 = _getUnitInfo('hst', 1);
    
    final mainColor = _getColor(unitAssignments[s1.$1] ?? 1);
    final cornerColor = _getColor(unitAssignments[h1.$1] ?? 0);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black54, width: 0.5),
      ),
      child: CustomPaint(
        painter: _SnowballPainter(mainColor: mainColor, cornerColor: cornerColor),
        child: showLabels
            ? Center(
                child: Text(
                  '${s1.$2}\n+${h1.$2}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _getTextColor(mainColor),
                  ),
                ),
              )
            : null,
      ),
    );
  }

  // Hourglass: 4 QST units
  Widget _buildHourglass(double size) {
    final cellSize = size / 2;
    
    // QST 1-2 are main fabric, 3-4 are background fabric
    final q1 = _getUnitInfo('qst', 1);
    final q2 = _getUnitInfo('qst', 2);
    final q3 = _getUnitInfo('qst', 3);
    final q4 = _getUnitInfo('qst', 4);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildQSTCell(q1.$1, q1.$2, cellSize, pointing: 'down-right', bgUnitKey: q3.$1),
            _buildQSTCell(q1.$1, q1.$2, cellSize, pointing: 'down-left', bgUnitKey: q3.$1),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildQSTCell(q2.$1, q2.$2, cellSize, pointing: 'up-right', bgUnitKey: q4.$1),
            _buildQSTCell(q2.$1, q2.$2, cellSize, pointing: 'up-left', bgUnitKey: q4.$1),
          ],
        ),
      ],
    );
  }

  // Generic grid for unknown blocks
  Widget _buildGenericGrid(double size) {
    final totalUnits = expandedUnits.length;
    final cols = totalUnits <= 4 ? 2 : 3;
    final cellSize = size / cols;

    List<Widget> cells = [];
    for (final unit in expandedUnits) {
      final key = unit['key'] as String;
      final type = unit['type'] as String;
      final localIndex = unit['localIndex'] as int;
      final label = '${_unitLabelPrefix(type)}$localIndex';
      
      cells.add(_buildUnitCell(
        unitKey: key,
        label: label,
        width: cellSize,
        height: cellSize,
      ));
    }

    return Wrap(children: cells);
  }

  // QST cell (quarter-square triangle)
  // Now accepts both main unit key and optional background unit key for full fabric assignment
  Widget _buildQSTCell(String unitKey, String label, double size, {
    required String pointing,
    String? bgUnitKey,
  }) {
    final isTappable = onUnitTap != null;
    final borderWidth = isTappable ? 2.0 : 0.0;
    final innerSize = isTappable ? size - (borderWidth * 2) : size;
    
    final fabricIndex = unitAssignments[unitKey] ?? 1;
    final color = _getColor(fabricIndex);
    // Use background unit assignment if provided, otherwise fall back to fabric index 0
    final bgFabricIndex = bgUnitKey != null ? (unitAssignments[bgUnitKey] ?? 0) : 0;
    final bgColor = _getColor(bgFabricIndex);

    Widget content = Container(
      width: innerSize,
      height: innerSize,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black54, width: 0.5),
      ),
      child: CustomPaint(
        painter: _QSTCellPainter(mainColor: color, bgColor: bgColor, pointing: pointing),
        child: showLabels
            ? Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: _getTextColor(color),
                    shadows: [Shadow(color: Colors.black.withOpacity(0.3), blurRadius: 2)],
                  ),
                ),
              )
            : null,
      ),
    );
    
    if (isTappable) {
      return GestureDetector(
        onTap: () => onUnitTap!(unitKey, label),
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.blue.withOpacity(0.3), width: borderWidth),
          ),
          child: content,
        ),
      );
    }
    
    return content;
  }

  // Flying goose cell
  Widget _buildFlyingGooseCell(String unitKey, String label, double width, double height) {
    final isTappable = onUnitTap != null;
    final borderWidth = isTappable ? 2.0 : 0.0;
    final innerWidth = isTappable ? width - (borderWidth * 2) : width;
    final innerHeight = isTappable ? height - (borderWidth * 2) : height;
    
    final fabricIndex = unitAssignments[unitKey] ?? 1;
    final color = _getColor(fabricIndex);
    final bgColor = _getColor(0);

    Widget content = Container(
      width: innerWidth,
      height: innerHeight,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black54, width: 0.5),
      ),
      child: CustomPaint(
        painter: _FlyingGoosePainter(mainColor: color, bgColor: bgColor),
        child: showLabels
            ? Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: _getTextColor(color),
                  ),
                ),
              )
            : null,
      ),
    );
    
    if (isTappable) {
      return GestureDetector(
        onTap: () => onUnitTap!(unitKey, label),
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.blue.withOpacity(0.3), width: borderWidth),
          ),
          child: content,
        ),
      );
    }
    
    return content;
  }
}

// ============================================================
// SimpleBlockEditor - Clean, focused block editor widget
// ============================================================

/// A simplified block editor that displays a grid of squares
/// Each square can be tapped to open a customization modal
/// Renders the original block design, with customizations overlaid
class SimpleBlockEditor extends StatelessWidget {
  final BlockTemplate? block; // Original block template
  final Map<String, int>? unitAssignments; // Original unit fabric assignments
  final List<Map<String, dynamic>>? expandedUnits; // Expanded units from template
  final int gridSize; // 3 for 9-patch, 2 for 4-patch, etc.
  final List<QuiltSquare> squares; // Customized squares
  final List<Color> fabrics;
  final bool showLabels;
  final Function(int squareIndex)? onSquareTap;
  
  const SimpleBlockEditor({
    super.key,
    this.block,
    this.unitAssignments,
    this.expandedUnits,
    this.gridSize = 3,
    required this.squares,
    required this.fabrics,
    this.showLabels = true,
    this.onSquareTap,
  });
  
  Color _getColor(int fabricIndex) {
    if (fabricIndex < 0 || fabricIndex >= fabrics.length) {
      return fabrics.isNotEmpty ? fabrics.first : Colors.grey;
    }
    return fabrics[fabricIndex];
  }
  
  QuiltSquare? _getSquare(int index) {
    for (final sq in squares) {
      if (sq.index == index) return sq;
    }
    return null;
  }
  
  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest.shortestSide;
          
          // If we have block template info, use it as the base
          if (block != null && unitAssignments != null && expandedUnits != null) {
            return Stack(
              children: [
                // Base layer: original block design
                Positioned.fill(
                  child: InteractiveBlockPreview(
                    block: block!,
                    fabrics: fabrics,
                    unitAssignments: unitAssignments!,
                    expandedUnits: expandedUnits!,
                    showLabels: showLabels,
                    onUnitTap: null,
                  ),
                ),
                // Overlay: grid of tappable squares (transparent unless customized)
                Positioned.fill(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(gridSize, (row) {
                      return Expanded(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(gridSize, (col) {
                            final index = row * gridSize + col;
                            return Expanded(
                              child: _buildSquareCell(index, size / gridSize),
                            );
                          }),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            );
          }
          
          // Fallback: simple grid if no block template
          final cellSize = size / gridSize;
          return SizedBox(
            width: size,
            height: size,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(gridSize, (row) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(gridSize, (col) {
                    final index = row * gridSize + col;
                    return _buildSquareCell(index, cellSize);
                  }),
                );
              }),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildSquareCell(int index, double size) {
    final square = _getSquare(index);
    final isTappable = onSquareTap != null;
    final hasCustomization = square != null;
    
    // Build the content based on the square's layout type
    Widget? content;
    
    if (hasCustomization) {
      // Has customization - render the customized layout
      if (square!.type == SquareLayoutType.solid) {
        final colorIndex = square.getFabric(0, 0);
        content = Container(
          color: _getColor(colorIndex),
          child: showLabels
              ? Center(
                  child: Text(
                    'S${index + 1}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: _getColor(colorIndex).computeLuminance() > 0.5
                          ? Colors.black87
                          : Colors.white,
                    ),
                  ),
                )
              : null,
        );
      } else {
        content = _buildLayoutContent(square, size);
      }
      
      // Apply rotation if needed
      if (square.rotationDegrees != 0) {
        content = Transform.rotate(
          angle: square.rotationDegrees * 3.14159 / 180,
          child: content,
        );
      }
    }
    // If no customization, content is null (transparent - original block shows through)
    
    // Wrap in gesture detector and container
    return GestureDetector(
      onTap: isTappable ? () => onSquareTap!(index) : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          border: Border.all(
            color: isTappable 
                ? (hasCustomization && square!.type != SquareLayoutType.solid
                    ? Colors.orange
                    : Colors.blue.withOpacity(0.3))
                : Colors.transparent,
            width: isTappable ? 2 : 0,
          ),
        ),
        child: content != null ? ClipRect(child: content) : null,
      ),
    );
  }
  
  Widget _buildLayoutContent(QuiltSquare square, double size) {
    switch (square.type) {
      case SquareLayoutType.hst:
        final c1 = _getColor(square.getFabric(0, 0));
        final c2 = _getColor(square.getFabric(1, 1));
        return CustomPaint(
          size: Size(size, size),
          painter: _HSTCellPainter(
            topLeftColor: c1,
            bottomRightColor: c2,
            flipHorizontal: false,
            flipVertical: false,
          ),
        );
        
      case SquareLayoutType.qst:
        final colors = List.generate(4, (i) => _getColor(square.getFabric(i, i % 2)));
        return CustomPaint(
          size: Size(size, size),
          painter: _QSTPreviewPainter(fabrics: colors, rotation: 0),
        );
        
      case SquareLayoutType.rectangle:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            return Expanded(
              child: Container(
                color: _getColor(square.getFabric(i, i % 2)),
              ),
            );
          }),
        );
        
      case SquareLayoutType.solid:
      default:
        return Container(color: _getColor(square.getFabric(0, 0)));
    }
  }
}

/// Modal dialog for customizing a quilt square
class SquareCustomizationModal extends StatefulWidget {
  final QuiltSquare? initialSquare;
  final int squareIndex;
  final int originalFabricIndex; // Original fabric index for this square
  final List<Color> fabrics;
  final List<String> fabricNames;
  final int totalBlocks; // Total number of blocks in quilt for "apply to all"
  
  const SquareCustomizationModal({
    super.key,
    this.initialSquare,
    required this.squareIndex,
    required this.originalFabricIndex,
    required this.fabrics,
    required this.fabricNames,
    required this.totalBlocks,
  });
  
  @override
  State<SquareCustomizationModal> createState() => _SquareCustomizationModalState();
}

class _SquareCustomizationModalState extends State<SquareCustomizationModal> {
  late SquareLayoutType _layoutType;
  late int _rotation;
  late List<int> _fabricIndices;
  bool _applyToAll = false;
  bool _isOriginal = false; // Track if we're showing original
  
  @override
  void initState() {
    super.initState();
    if (widget.initialSquare != null) {
      // Has customization
      _layoutType = widget.initialSquare!.type;
      _rotation = widget.initialSquare!.rotationDegrees;
      _fabricIndices = widget.initialSquare!.fabricIndices.toList();
      _isOriginal = false;
    } else {
      // No customization - show original
      _layoutType = SquareLayoutType.solid;
      _rotation = 0;
      _fabricIndices = [widget.originalFabricIndex];
      _isOriginal = true;
    }
  }
  
  void _onLayoutTypeChanged(SquareLayoutType? type) {
    if (type == null) return;
    setState(() {
      _layoutType = type;
      _fabricIndices = QuiltSquare.defaultFabricsForType(type);
      _isOriginal = false;
    });
  }
  
  void _onRevertToOriginal() {
    setState(() {
      _isOriginal = true;
      _layoutType = SquareLayoutType.solid;
      _rotation = 0;
      _fabricIndices = [widget.originalFabricIndex];
    });
  }
  
  void _onRotationChanged(int degrees) {
    setState(() => _rotation = degrees);
  }
  
  void _onFabricChanged(int partIndex, int fabricIndex) {
    setState(() {
      if (partIndex < _fabricIndices.length) {
        _fabricIndices[partIndex] = fabricIndex;
      }
    });
  }
  
  Color _getColor(int index) {
    if (index < 0 || index >= widget.fabrics.length) {
      return widget.fabrics.isNotEmpty ? widget.fabrics.first : Colors.grey;
    }
    return widget.fabrics[index];
  }
  
  int get _partCount {
    switch (_layoutType) {
      case SquareLayoutType.solid:
        return 1;
      case SquareLayoutType.hst:
        return 2;
      case SquareLayoutType.qst:
        return 4;
      case SquareLayoutType.rectangle:
        return 3;
    }
  }
  
  String _partName(int index) {
    switch (_layoutType) {
      case SquareLayoutType.solid:
        return 'Color';
      case SquareLayoutType.hst:
        return index == 0 ? 'Top-Left' : 'Bottom-Right';
      case SquareLayoutType.qst:
        return ['Top', 'Right', 'Bottom', 'Left'][index];
      case SquareLayoutType.rectangle:
        return ['Top', 'Middle', 'Bottom'][index];
    }
  }
  
  Widget _buildPreview() {
    Widget previewContent;
    
    if (_isOriginal) {
      // Show original solid square
      previewContent = Container(
        color: _getColor(widget.originalFabricIndex),
      );
    } else {
      final square = QuiltSquare(
        index: widget.squareIndex,
        type: _layoutType,
        rotationDegrees: _rotation,
        fabricIndices: _fabricIndices,
      );
      previewContent = Transform.rotate(
        angle: _rotation * 3.14159 / 180,
        child: _buildLayoutPreview(square),
      );
    }
    
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        border: Border.all(
          color: _isOriginal ? Colors.green : Colors.grey,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: previewContent,
      ),
    );
  }
  
  Widget _buildLayoutPreview(QuiltSquare square) {
    switch (square.type) {
      case SquareLayoutType.hst:
        return CustomPaint(
          size: const Size(120, 120),
          painter: _HSTCellPainter(
            topLeftColor: _getColor(square.getFabric(0, 0)),
            bottomRightColor: _getColor(square.getFabric(1, 1)),
            flipHorizontal: false,
            flipVertical: false,
          ),
        );
        
      case SquareLayoutType.qst:
        return CustomPaint(
          size: const Size(120, 120),
          painter: _QSTPreviewPainter(
            fabrics: List.generate(4, (i) => _getColor(square.getFabric(i, i % 2))),
            rotation: 0,
          ),
        );
        
      case SquareLayoutType.rectangle:
        return Column(
          children: List.generate(3, (i) {
            return Expanded(
              child: Container(color: _getColor(square.getFabric(i, i % 2))),
            );
          }),
        );
        
      case SquareLayoutType.solid:
      default:
        return Container(color: _getColor(square.getFabric(0, 0)));
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 600,
        constraints: const BoxConstraints(maxHeight: 700),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Text(
              'Customize Square ${widget.squareIndex + 1}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            
            // Main content row: Preview on left, Options on right
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left: Preview
                Column(
                  children: [
                    Text(
                      _isOriginal ? 'Preview (Original)' : 'Preview',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _isOriginal ? Colors.green[700] : null,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildPreview(),
                  ],
                ),
                const SizedBox(width: 32),
                
                // Right: Layout Type and Rotation side by side
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Layout Type and Rotation in a row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Layout Type
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Layout Type:', style: TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                // Revert to Original option
                                RadioListTile<bool>(
                                  title: const Text('Original', style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
                                  subtitle: const Text('Revert to block template', style: TextStyle(fontSize: 12)),
                                  value: true,
                                  groupValue: _isOriginal,
                                  onChanged: (value) {
                                    if (value == true) _onRevertToOriginal();
                                  },
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                                const Divider(height: 1),
                                // Layout type options
                                ...SquareLayoutType.values.map((type) => RadioListTile<SquareLayoutType>(
                                  title: Text(_layoutTypeName(type), style: const TextStyle(fontSize: 14)),
                                  value: type,
                                  groupValue: _isOriginal ? null : _layoutType,
                                  onChanged: (value) {
                                    if (value != null) _onLayoutTypeChanged(value);
                                  },
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                )),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          // Rotation
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Rotation:', style: TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [0, 90, 180, 270].map((deg) => _buildRotationButton(deg)).toList(),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            // Fabric Colors
            if (_partCount > 0) ...[
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 8),
              const Text('Colors:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: List.generate(_partCount, (i) => SizedBox(
                  width: 180,
                  child: Row(
                    children: [
                      SizedBox(width: 70, child: Text('${_partName(i)}:')),
                      Expanded(
                        child: DropdownButton<int>(
                          value: i < _fabricIndices.length 
                              ? _fabricIndices[i].clamp(0, widget.fabrics.length - 1)
                              : 0,
                          isExpanded: true,
                          items: List.generate(widget.fabrics.length, (fi) {
                            return DropdownMenuItem(
                              value: fi,
                              child: Row(
                                children: [
                                  Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: widget.fabrics[fi],
                                      border: Border.all(color: Colors.black54),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      widget.fabricNames.length > fi 
                                          ? widget.fabricNames[fi] 
                                          : 'Fabric ${fi + 1}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          onChanged: (value) {
                            if (value != null) _onFabricChanged(i, value);
                          },
                        ),
                      ),
                    ],
                  ),
                )),
              ),
            ],
            
            // Apply to all
            const SizedBox(height: 16),
            const Divider(),
            CheckboxListTile(
              title: const Text('Apply to all blocks'),
              subtitle: Text('Update all ${widget.totalBlocks} blocks'),
              value: _applyToAll,
              onChanged: (value) => setState(() => _applyToAll = value ?? false),
              contentPadding: EdgeInsets.zero,
            ),
            
            // Actions
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    QuiltSquare? result;
                    if (!_isOriginal) {
                      result = QuiltSquare(
                        index: widget.squareIndex,
                        type: _layoutType,
                        rotationDegrees: _rotation,
                        fabricIndices: List.from(_fabricIndices),
                      );
                    }
                    // If _isOriginal, result is null (which means revert)
                    Navigator.pop(context, {'square': result, 'applyToAll': _applyToAll});
                  },
                  child: const Text('Apply'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildRotationButton(int degrees) {
    final isSelected = _rotation == degrees;
    return GestureDetector(
      onTap: () => _onRotationChanged(degrees),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey,
            width: isSelected ? 3 : 1,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Center(
          child: Transform.rotate(
            angle: degrees * 3.14159 / 180,
            child: const Icon(Icons.arrow_upward, size: 24),
          ),
        ),
      ),
    );
  }
  
  String _layoutTypeName(SquareLayoutType type) {
    switch (type) {
      case SquareLayoutType.solid:
        return 'Solid';
      case SquareLayoutType.hst:
        return 'Half-Square Triangle (HST)';
      case SquareLayoutType.qst:
        return 'Quarter-Square Triangle (QST)';
      case SquareLayoutType.rectangle:
        return 'Rectangles (3 strips)';
    }
  }
}

// Custom painter for HST cells
class _HSTCellPainter extends CustomPainter {
  final Color topLeftColor;
  final Color bottomRightColor;
  final bool flipHorizontal;
  final bool flipVertical;

  _HSTCellPainter({
    required this.topLeftColor,
    required this.bottomRightColor,
    this.flipHorizontal = false,
    this.flipVertical = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final topLeft = Paint()..color = topLeftColor;
    final bottomRight = Paint()..color = bottomRightColor;

    // Draw background
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), topLeft);

    // Draw diagonal triangle
    final path = Path();
    if (!flipHorizontal && !flipVertical) {
      // Default: diagonal from top-left to bottom-right
      path.moveTo(size.width, 0);
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();
    } else if (flipHorizontal && !flipVertical) {
      // Diagonal from top-right to bottom-left
      path.moveTo(0, 0);
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();
    } else if (!flipHorizontal && flipVertical) {
      // Diagonal from bottom-left to top-right
      path.moveTo(0, 0);
      path.lineTo(size.width, 0);
      path.lineTo(size.width, size.height);
      path.close();
    } else {
      // Both flipped
      path.moveTo(0, 0);
      path.lineTo(size.width, 0);
      path.lineTo(0, size.height);
      path.close();
    }
    canvas.drawPath(path, bottomRight);
  }

  @override
  bool shouldRepaint(covariant _HSTCellPainter oldDelegate) {
    return oldDelegate.topLeftColor != topLeftColor ||
        oldDelegate.bottomRightColor != bottomRightColor;
  }
}

// Custom painter for 4-way split QST (for unit customization)
class _QSTCustomPainter extends CustomPainter {
  final List<Color> colors; // 4 colors for 4 triangles: top, right, bottom, left

  _QSTCustomPainter({required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Top triangle
    final topPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(cx, cy)
      ..close();
    canvas.drawPath(topPath, Paint()..color = colors.isNotEmpty ? colors[0] : Colors.grey);

    // Right triangle
    final rightPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(cx, cy)
      ..close();
    canvas.drawPath(rightPath, Paint()..color = colors.length > 1 ? colors[1] : Colors.grey);

    // Bottom triangle
    final bottomPath = Path()
      ..moveTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..lineTo(cx, cy)
      ..close();
    canvas.drawPath(bottomPath, Paint()..color = colors.length > 2 ? colors[2] : Colors.grey);

    // Left triangle
    final leftPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, 0)
      ..lineTo(cx, cy)
      ..close();
    canvas.drawPath(leftPath, Paint()..color = colors.length > 3 ? colors[3] : Colors.grey);
  }

  @override
  bool shouldRepaint(covariant _QSTCustomPainter oldDelegate) {
    return true; // Always repaint when colors might change
  }
}

// Custom painter for QST cells
class _QSTCellPainter extends CustomPainter {
  final Color mainColor;
  final Color bgColor;
  final String pointing;

  _QSTCellPainter({required this.mainColor, required this.bgColor, required this.pointing});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = bgColor;
    final main = Paint()..color = mainColor;

    // Fill background
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    // Draw pointing triangles
    final cx = size.width / 2;
    final cy = size.height / 2;

    final path = Path();
    if (pointing == 'up' || pointing == 'up-left' || pointing == 'up-right') {
      path.moveTo(0, size.height);
      path.lineTo(cx, cy);
      path.lineTo(size.width, size.height);
      path.close();
    } else if (pointing == 'down' || pointing == 'down-left' || pointing == 'down-right') {
      path.moveTo(0, 0);
      path.lineTo(cx, cy);
      path.lineTo(size.width, 0);
      path.close();
    } else if (pointing == 'left') {
      path.moveTo(size.width, 0);
      path.lineTo(cx, cy);
      path.lineTo(size.width, size.height);
      path.close();
    } else if (pointing == 'right') {
      path.moveTo(0, 0);
      path.lineTo(cx, cy);
      path.lineTo(0, size.height);
      path.close();
    }
    canvas.drawPath(path, main);
  }

  @override
  bool shouldRepaint(covariant _QSTCellPainter oldDelegate) {
    return oldDelegate.mainColor != mainColor || oldDelegate.bgColor != bgColor;
  }
}

// QST Preview Painter for the rotation dialog
class _QSTPreviewPainter extends CustomPainter {
  final List<Color> fabrics;
  final int rotation;

  _QSTPreviewPainter({required this.fabrics, required this.rotation});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    
    // 4 triangles: Top, Right, Bottom, Left (indices 0, 1, 2, 3)
    // Rotation shifts which fabric goes where
    final triangles = [
      [Offset(0, 0), Offset(cx, cy), Offset(size.width, 0)],       // Top
      [Offset(size.width, 0), Offset(cx, cy), Offset(size.width, size.height)], // Right
      [Offset(size.width, size.height), Offset(cx, cy), Offset(0, size.height)], // Bottom
      [Offset(0, size.height), Offset(cx, cy), Offset(0, 0)],       // Left
    ];
    
    for (int i = 0; i < 4; i++) {
      final fabricIndex = (i + rotation) % 4;
      final color = fabrics.length > fabricIndex ? fabrics[fabricIndex] : Colors.grey;
      final paint = Paint()..color = color;
      
      final path = Path()
        ..moveTo(triangles[i][0].dx, triangles[i][0].dy)
        ..lineTo(triangles[i][1].dx, triangles[i][1].dy)
        ..lineTo(triangles[i][2].dx, triangles[i][2].dy)
        ..close();
      
      canvas.drawPath(path, paint);
    }
    
    // Draw center lines for clarity
    final linePaint = Paint()
      ..color = Colors.black26
      ..strokeWidth = 0.5;
    canvas.drawLine(Offset(0, 0), Offset(size.width, size.height), linePaint);
    canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), linePaint);
  }

  @override
  bool shouldRepaint(covariant _QSTPreviewPainter oldDelegate) {
    return oldDelegate.rotation != rotation || oldDelegate.fabrics != fabrics;
  }
}

// Custom painter for Flying Goose cells
class _FlyingGoosePainter extends CustomPainter {
  final Color mainColor;
  final Color bgColor;

  _FlyingGoosePainter({required this.mainColor, required this.bgColor});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = bgColor;
    final main = Paint()..color = mainColor;

    // Fill background
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    // Draw center triangle (goose)
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, main);
  }

  @override
  bool shouldRepaint(covariant _FlyingGoosePainter oldDelegate) {
    return oldDelegate.mainColor != mainColor || oldDelegate.bgColor != bgColor;
  }
}

// Custom painter for Snowball corners
class _SnowballPainter extends CustomPainter {
  final Color mainColor;
  final Color cornerColor;

  _SnowballPainter({required this.mainColor, required this.cornerColor});

  @override
  void paint(Canvas canvas, Size size) {
    final main = Paint()..color = mainColor;
    final corner = Paint()..color = cornerColor;

    // Fill main square
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), main);

    // Draw corner triangles
    final cornerSize = size.width * 0.25;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(cornerSize, 0)
        ..lineTo(0, cornerSize)
        ..close(),
      corner,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width, 0)
        ..lineTo(size.width - cornerSize, 0)
        ..lineTo(size.width, cornerSize)
        ..close(),
      corner,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height)
        ..lineTo(cornerSize, size.height)
        ..lineTo(0, size.height - cornerSize)
        ..close(),
      corner,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width, size.height)
        ..lineTo(size.width - cornerSize, size.height)
        ..lineTo(size.width, size.height - cornerSize)
        ..close(),
      corner,
    );
  }

  @override
  bool shouldRepaint(covariant _SnowballPainter oldDelegate) {
    return oldDelegate.mainColor != mainColor || oldDelegate.cornerColor != cornerColor;
  }
}

// ------------------------------------------------------------
// Multi-fabric Block Preview Painter (Legacy - kept for results screen)
// ------------------------------------------------------------
class BlockPreviewPainterMultiFabric extends CustomPainter {
  final BlockTemplate block;
  final List<Color> fabrics;
  final Map<String, int> unitAssignments;

  BlockPreviewPainterMultiFabric({
    required this.block,
    required this.fabrics,
    required this.unitAssignments,
  });

  Color _getColor(int fabricIndex) {
    if (fabricIndex < 0 || fabricIndex >= fabrics.length) {
      return fabrics.isNotEmpty ? fabrics.first : Colors.grey;
    }
    return fabrics[fabricIndex];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double d = size.shortestSide;
    final double margin = d * 0.02;
    final Rect blockRect = Rect.fromLTWH(
      (size.width - d) / 2 + margin,
      (size.height - d) / 2 + margin,
      d - 2 * margin,
      d - 2 * margin,
    );

    // For simplicity, use first two fabrics as background/main for the preview
    final bg = _getColor(0);
    final main = _getColor(1);

    // Use existing painters with the fabric colors
    final painter = BlockPreviewPainter(
      block: block,
      backgroundColor: bg,
      mainColor: main,
    );
    painter.paint(canvas, size);
  }

  @override
  bool shouldRepaint(covariant BlockPreviewPainterMultiFabric oldDelegate) {
    return oldDelegate.block.id != block.id ||
        oldDelegate.fabrics != fabrics ||
        oldDelegate.unitAssignments != unitAssignments;
  }
}

// ------------------------------------------------------------
// 6. RESULTS SCREEN (Multi-Fabric Version)
// ------------------------------------------------------------
class ResultsScreen extends StatefulWidget {
  final ProjectModel project;
  final int projectIndex;

  const ResultsScreen({super.key, required this.project, required this.projectIndex});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late ProjectModel project;

  @override
  void initState() {
    super.initState();
    project = widget.project;
  }

  Future<void> _editProject() async {
    final updatedProject = await Navigator.push<ProjectModel?>(
      context,
      MaterialPageRoute(
        builder: (_) => PlannerScreen(
          existingProject: project,
          projectIndex: widget.projectIndex,
        ),
      ),
    );

    if (updatedProject != null) {
      // Update in Hive
      final box = Hive.box<ProjectModel>('projects');
      await box.putAt(widget.projectIndex, updatedProject);
      
      // Update local state
      setState(() {
        project = updatedProject;
      });
    }
  }

  /// Build unit assignments map from the project's saved assignments
  Map<String, int> _buildUnitAssignmentsMap() {
    final Map<String, int> map = {};
    if (project.unitAssignments != null) {
      for (final assignment in project.unitAssignments!) {
        map[assignment.unitKey] = assignment.fabricIndex;
      }
    }
    return map;
  }

  /// Build expanded units list for the preview widget
  List<Map<String, dynamic>> _getExpandedUnits() {
    final List<Map<String, dynamic>> expanded = [];
    int globalIndex = 0;
    final Map<String, int> typeCounters = {};

    for (final unit in project.block.units) {
      for (int i = 0; i < unit.count; i++) {
        typeCounters[unit.type] = (typeCounters[unit.type] ?? 0) + 1;
        expanded.add({
          'key': '${unit.type}_$globalIndex',
          'type': unit.type,
          'localIndex': typeCounters[unit.type]!,
          'globalIndex': globalIndex,
          'defaultFabric': unit.fabricId == 'background' ? 0 : 1,
        });
        globalIndex++;
      }
    }
    return expanded;
  }

  // Round UP to nearest 1/4 yard for shopping.
  double _roundUpToQuarter(double yards) {
    if (yards <= 0) return 0;
    return (yards * 4).ceil() / 4.0;
  }

  // Compute quilt top size (no borders) in inches.
  Map<String, double> _computeTopSize() {
    final width = project.blockSizeIn * project.cols;
    final height = project.blockSizeIn * project.rows;
    return {'width': width, 'height': height};
  }

  /// Count how many units of a given type are assigned to each fabric.
  /// Returns a map: fabricIndex -> count
  Map<int, int> _countUnitsByFabric(String unitType) {
    final Map<int, int> counts = {};
    final fabrics = project.fabricList;

    // Initialize counts for all fabrics
    for (int i = 0; i < fabrics.length; i++) {
      counts[i] = 0;
    }

    // Count based on unit assignments
    if (project.unitAssignments != null && project.unitAssignments!.isNotEmpty) {
      for (final assignment in project.unitAssignments!) {
        if (assignment.unitKey.startsWith('${unitType}_')) {
          final fabricIndex = assignment.fabricIndex.clamp(0, fabrics.length - 1);
          counts[fabricIndex] = (counts[fabricIndex] ?? 0) + 1;
        }
      }
    } else {
      // Fallback to legacy system based on template fabricId
      int unitIndex = 0;
      for (final unit in project.block.units) {
        if (unit.type == unitType) {
          final defaultFabric = unit.fabricId == 'background' ? 0 : 1;
          counts[defaultFabric] = (counts[defaultFabric] ?? 0) + unit.count;
        }
        unitIndex++;
      }
    }

    return counts;
  }

  @override
  Widget build(BuildContext context) {
    // ------------------------------------------------------
    // BASIC SIZES
    // ------------------------------------------------------
    final topSize = _computeTopSize();
    final double topWidth = topSize['width']!;
    final double topHeight = topSize['height']!;
    final int totalBlocks = project.rows * project.cols;

    // ------------------------------------------------------
    // CONSTANTS + USER OPTIONS
    // ------------------------------------------------------
    const double fabricWidthIn = 40.0; // usable WOF
    const double seamAllowanceIn = 0.25; // 1/4" seams
    const double bindingExtraLengthIn = 10.0; // extra for joins/corners

    final double borderWidthIn = project.borderWidthIn;
    final double bindingStripWidthIn = project.bindingStripWidthIn;
    final double backingExtraIn = project.backingExtraIn;

    // Quilt size including borders.
    final double quiltWidthWithBorder = topWidth + 2 * borderWidthIn;
    final double quiltHeightWithBorder = topHeight + 2 * borderWidthIn;

    // Get fabric list
    final fabrics = project.fabricList;

    // ------------------------------------------------------
    // PER-FABRIC YARDAGE CALCULATION
    // ------------------------------------------------------
    final squaresByFabric = _countUnitsByFabric('square');
    final rectsByFabric = _countUnitsByFabric('rectangle');
    final hstsByFabric = _countUnitsByFabric('hst');
    final qstsByFabric = _countUnitsByFabric('qst');

    // Calculate yardage for each fabric
    final Map<int, double> fabricYardage = {};
    final Map<int, Map<String, dynamic>> fabricDetails = {};

    final BlockUnit? rectUnit = project.block.firstUnitOfType('rectangle');

    for (int i = 0; i < fabrics.length; i++) {
      double totalYards = 0;
      final details = <String, dynamic>{
        'squares': 0,
        'squareYards': 0.0,
        'rects': 0,
        'rectYards': 0.0,
        'hsts': 0,
        'hstYards': 0.0,
        'qsts': 0,
        'qstYards': 0.0,
      };

      // Squares
      final squareCount = squaresByFabric[i] ?? 0;
      if (squareCount > 0) {
        final result = computeSimpleYardage(
          rows: project.rows,
          cols: project.cols,
          finishedBlockSizeIn: project.blockSizeIn,
          squaresPerBlock: squareCount,
        );
        totalYards += result.yards;
        details['squares'] = squareCount * totalBlocks;
        details['squareYards'] = result.yards;
      }

      // Rectangles
      final rectCount = rectsByFabric[i] ?? 0;
      if (rectCount > 0 && rectUnit != null) {
        final widthFrac = rectUnit.widthFractionOfBlock ?? 1.0;
        final heightFrac = rectUnit.heightFractionOfBlock ?? (1.0 / 3.0);
        final result = computeRectangleYardage(
          totalBlocks: totalBlocks,
          rectanglesPerBlock: rectCount,
          finishedRectWidthIn: project.blockSizeIn * widthFrac,
          finishedRectHeightIn: project.blockSizeIn * heightFrac,
        );
        totalYards += result.yards;
        details['rects'] = rectCount * totalBlocks;
        details['rectYards'] = result.yards;
      }

      // HSTs
      final hstCount = hstsByFabric[i] ?? 0;
      if (hstCount > 0) {
        final result = computeHstYardage(
          rows: project.rows,
          cols: project.cols,
          hstsPerBlock: hstCount,
          finishedHstSizeIn: project.blockSizeIn / 2.0,
        );
        totalYards += result.yards;
        details['hsts'] = hstCount * totalBlocks;
        details['hstYards'] = result.yards;
      }

      // QSTs (treat similar to HSTs)
      final qstCount = qstsByFabric[i] ?? 0;
      if (qstCount > 0) {
        final result = computeHstYardage(
          rows: project.rows,
          cols: project.cols,
          hstsPerBlock: qstCount,
          finishedHstSizeIn: project.blockSizeIn / 2.0,
          extraForHstIn: 1.25, // QSTs need slightly more
        );
        totalYards += result.yards;
        details['qsts'] = qstCount * totalBlocks;
        details['qstYards'] = result.yards;
      }

      fabricYardage[i] = totalYards;
      fabricDetails[i] = details;
    }

    // ------------------------------------------------------
    // BORDERS
    // ------------------------------------------------------
    double borderYards = 0;
    int borderStripsNeeded = 0;
    double borderCutWidthIn = 0;
    double totalBorderLengthIn = 0;
    final borderFabricIndex = (project.borderFabricIndex ?? 0).clamp(0, fabrics.length - 1);

    if (borderWidthIn > 0) {
      borderCutWidthIn = borderWidthIn + 2 * seamAllowanceIn;
      totalBorderLengthIn = 2 * topWidth + 2 * (topHeight + 2 * borderWidthIn);
      borderStripsNeeded = (totalBorderLengthIn / fabricWidthIn).ceil();
      borderYards = (borderStripsNeeded * borderCutWidthIn) / 36.0;
      fabricYardage[borderFabricIndex] = (fabricYardage[borderFabricIndex] ?? 0) + borderYards;
    }

    // ------------------------------------------------------
    // BINDING
    // ------------------------------------------------------
    final double quiltPerimeterIn = 2 * (quiltWidthWithBorder + quiltHeightWithBorder);
    final double bindingLengthNeededIn = quiltPerimeterIn + bindingExtraLengthIn;
    final int bindingStripsNeeded = (bindingLengthNeededIn / fabricWidthIn).ceil();
    final double bindingYards = (bindingStripsNeeded * bindingStripWidthIn) / 36.0;
    final bindingFabricIndex = (project.bindingFabricIndex ?? 0).clamp(0, fabrics.length - 1);
    fabricYardage[bindingFabricIndex] = (fabricYardage[bindingFabricIndex] ?? 0) + bindingYards;

    // ------------------------------------------------------
    // BACKING
    // ------------------------------------------------------
    final double backingWidthIn = quiltWidthWithBorder + 2 * backingExtraIn;
    final double backingHeightIn = quiltHeightWithBorder + 2 * backingExtraIn;
    final int backingPanels = (backingWidthIn / fabricWidthIn).ceil();
    final double backingYards = (backingPanels * backingHeightIn) / 36.0;

    // ------------------------------------------------------
    // TOTALS
    // ------------------------------------------------------
    double grandTotalYards = backingYards;
    for (final yards in fabricYardage.values) {
      grandTotalYards += yards;
    }

    // ------------------------------------------------------
    // UI
    // ------------------------------------------------------
    return Scaffold(
      appBar: AppBar(
        title: Text(project.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Project',
            onPressed: _editProject,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Basic project info ---
              Text('Pattern: ${project.blockName}'),
              Text('Blocks: $totalBlocks (${project.rows} × ${project.cols})'),
              Text('Fabrics: ${fabrics.length}'),
              const SizedBox(height: 12),

              // --- Size info ---
              Text(
                'Top size (no borders): ${topWidth.toStringAsFixed(1)}" × ${topHeight.toStringAsFixed(1)}"',
              ),
              Text(
                'Approx size with ${borderWidthIn.toStringAsFixed(1)}" borders: '
                '${quiltWidthWithBorder.toStringAsFixed(1)}" × ${quiltHeightWithBorder.toStringAsFixed(1)}"',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 20),

              // =====================
              // SHOPPING SUMMARY
              // =====================
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🛒 Shopping List (rounded to 1/4 yard)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),

                    // Per-fabric summary
                    ...List.generate(fabrics.length, (i) {
                      final fabric = fabrics[i];
                      final yards = fabricYardage[i] ?? 0;
                      if (yards <= 0) return const SizedBox.shrink();

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: fabric.color,
                                border: Border.all(color: Colors.black26),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(fabric.name)),
                            Text(
                              '${_roundUpToQuarter(yards).toStringAsFixed(2)} yards',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      );
                    }),

                    // Backing
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              border: Border.all(color: Colors.black26),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Icon(Icons.layers, size: 14),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(child: Text('Backing')),
                          Text(
                            '${_roundUpToQuarter(backingYards).toStringAsFixed(2)} yards',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),

                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TOTAL', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                          '${_roundUpToQuarter(grandTotalYards).toStringAsFixed(2)} yards',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // =====================
              // BLOCK PREVIEW (with actual fabric assignments)
              // =====================
              const Text(
                'Block Preview',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: InteractiveBlockPreview(
                    block: project.block,
                    fabrics: fabrics.map((f) => f.color).toList(),
                    unitAssignments: _buildUnitAssignmentsMap(),
                    expandedUnits: _getExpandedUnits(),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // =====================
              // QUILT LAYOUT (with actual fabric assignments)
              // =====================
              const Text(
                'Quilt Layout',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 250,
                width: double.infinity,
                child: Center(
                  child: FittedBox(
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: fabrics.length > borderFabricIndex
                              ? fabrics[borderFabricIndex].color
                              : Colors.grey,
                          width: 10,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(project.rows, (row) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(project.cols, (col) {
                              return Container(
                                width: 60,
                                height: 60,
                                margin: const EdgeInsets.all(1),
                                child: InteractiveBlockPreview(
                                  block: project.block,
                                  fabrics: fabrics.map((f) => f.color).toList(),
                                  unitAssignments: _buildUnitAssignmentsMap(),
                                  expandedUnits: _getExpandedUnits(),
                                  showLabels: false,
                                ),
                              );
                            }),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),

              const Divider(height: 32),

              // =====================
              // FABRIC DETAILS
              // =====================
              const Text(
                'Fabric Breakdown',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              ...List.generate(fabrics.length, (i) {
                final fabric = fabrics[i];
                final details = fabricDetails[i] ?? {};
                final totalYards = fabricYardage[i] ?? 0;

                // Check if this fabric is used for borders/binding
                final hasBorder = borderWidthIn > 0 && borderFabricIndex == i;
                final hasBinding = bindingFabricIndex == i;

                if (totalYards <= 0) return const SizedBox.shrink();

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    leading: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: fabric.color,
                        border: Border.all(color: Colors.black26),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    title: Text(fabric.name),
                    subtitle: Text('${_roundUpToQuarter(totalYards).toStringAsFixed(2)} yards'),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if ((details['squares'] ?? 0) > 0)
                              Text('• ${details['squares']} squares: ${(details['squareYards'] as double).toStringAsFixed(2)} yards'),
                            if ((details['rects'] ?? 0) > 0)
                              Text('• ${details['rects']} rectangles: ${(details['rectYards'] as double).toStringAsFixed(2)} yards'),
                            if ((details['hsts'] ?? 0) > 0)
                              Text('• ${details['hsts']} HSTs: ${(details['hstYards'] as double).toStringAsFixed(2)} yards'),
                            if ((details['qsts'] ?? 0) > 0)
                              Text('• ${details['qsts']} QSTs: ${(details['qstYards'] as double).toStringAsFixed(2)} yards'),
                            if (hasBorder)
                              Text('• Borders: ${borderYards.toStringAsFixed(2)} yards'),
                            if (hasBinding)
                              Text('• Binding: ${bindingYards.toStringAsFixed(2)} yards'),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),

              // Backing details
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  leading: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      border: Border.all(color: Colors.black26),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Icon(Icons.layers, size: 16),
                  ),
                  title: const Text('Backing'),
                  subtitle: Text('${_roundUpToQuarter(backingYards).toStringAsFixed(2)} yards'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Assumptions:', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text('• WOF = ${fabricWidthIn.toStringAsFixed(0)}" usable'),
                          Text('• Extra: ${backingExtraIn.toStringAsFixed(1)}" on each side'),
                          Text('• Size: ${backingWidthIn.toStringAsFixed(1)}" × ${backingHeightIn.toStringAsFixed(1)}"'),
                          Text('• Panels needed: $backingPanels'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              const Text(
                'Shopping list is rounded UP to the nearest 1/4 yard so you don\'t run short.',
                style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// BlockPreviewPainter
// ------------------------------------------------------------
//
// Draws a simple color preview of the block based on its id.
//
// This is NOT a perfect quilt-accurate rendering, but a visual
// approximation that:
//
//   - For Nine Patch: shows a 3×3 grid with background + main.
//   - For Churn Dash: shows center square, bars, and HST corners.
//   - For Ohio Star: shows a rough star (center + points).
//
// All of this is just for visualization; yardage math is still
// controlled by the block template + yardage_engine.
// ------------------------------------------------------------
// BlockPreviewPainter (closer to real block diagrams)
// ------------------------------------------------------------
//
// NOTE: We still only have TWO fabrics in the yardage engine:
//   - background (project.backgroundColor)
//   - main       (project.mainColor)
//
// So:
//   • Nine Patch: 5 background squares, 4 main squares
//   • Churn Dash: background center, main rails + corner triangles
//   • Ohio Star:  main center, background corners, main star points
//
// The shapes here are *stylized* but line up with traditional blocks
// and your reference pictures.
// ------------------------------------------------------------
class BlockPreviewPainter extends CustomPainter {
  final BlockTemplate block;
  final Color backgroundColor;
  final Color mainColor;

  BlockPreviewPainter({
    required this.block,
    required this.backgroundColor,
    required this.mainColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double d = size.shortestSide;
    final double margin = d * 0.05;
    final Rect blockRect = Rect.fromLTWH(
      (size.width - d) / 2 + margin,
      (size.height - d) / 2 + margin,
      d - 2 * margin,
      d - 2 * margin,
    );

    switch (block.id) {
      case 'nine_patch':
        _paintNinePatch(canvas, blockRect);
        break;
      case 'churn_dash':
        _paintChurnDash(canvas, blockRect);
        break;
      case 'ohio_star':
        _paintOhioStar(canvas, blockRect);
        break;
      case 'pinwheel':
        _paintPinwheel(canvas, blockRect);
        break;
      case 'four_patch':
        _paintFourPatch(canvas, blockRect);
        break;
      case 'rail_fence':
        _paintRailFence(canvas, blockRect);
        break;
      case 'log_cabin':
        _paintLogCabin(canvas, blockRect);
        break;
      case 'sawtooth_star':
        _paintSawtoothStar(canvas, blockRect);
        break;
      case 'flying_geese':
        _paintFlyingGeese(canvas, blockRect);
        break;
      case 'snowball':
        _paintSnowball(canvas, blockRect);
        break;
      case 'hourglass':
        _paintHourglass(canvas, blockRect);
        break;
      default:
        _paintNinePatch(canvas, blockRect);
    }
  }

  // ===========================
  //  Nine Patch Painter
  // ===========================
  void _paintNinePatch(Canvas canvas, Rect rect) {
    final double cellW = rect.width / 3;
    final double cellH = rect.height / 3;

    final Paint bg = Paint()..color = backgroundColor;
    final Paint main = Paint()..color = mainColor;
    final Paint border = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        final Rect cell = Rect.fromLTWH(
          rect.left + c * cellW,
          rect.top + r * cellH,
          cellW,
          cellH,
        );

        final bool isMain =
            (r == 0 && c == 1) ||
            (r == 1 && c == 0) ||
            (r == 1 && c == 2) ||
            (r == 2 && c == 1);

        canvas.drawRect(cell, isMain ? main : bg);
        canvas.drawRect(cell, border);
      }
    }
  }

  // ===========================
  //  Churn Dash Painter
  // ===========================
  //
  // Traditional Churn Dash layout (3x3 grid):
  //
  //   [HST ][rail][HST ]
  //   [rail][ctr ][rail]
  //   [HST ][rail][HST ]
  //
  // - Corner HSTs: main triangle points toward center
  // - Rails: rectangles split into main + background halves
  // - Center: background square
  //
  void _paintChurnDash(Canvas canvas, Rect rect) {
    final double cellW = rect.width / 3;
    final double cellH = rect.height / 3;

    final Paint bg = Paint()..color = backgroundColor;
    final Paint main = Paint()..color = mainColor;
    final Paint border = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    Rect cell(int r, int c) {
      return Rect.fromLTWH(
        rect.left + c * cellW,
        rect.top + r * cellH,
        cellW,
        cellH,
      );
    }

    // Fill background
    canvas.drawRect(rect, bg);

    // Center square (background)
    canvas.drawRect(cell(1, 1), bg);

    // Rails - each rail cell has two rectangles (main and background)
    // Top rail (row 0, col 1) - horizontal split
    Rect topCell = cell(0, 1);
    canvas.drawRect(
      Rect.fromLTWH(topCell.left, topCell.top, topCell.width, topCell.height / 2),
      bg,
    );
    canvas.drawRect(
      Rect.fromLTWH(topCell.left, topCell.top + topCell.height / 2, topCell.width, topCell.height / 2),
      main,
    );

    // Bottom rail (row 2, col 1) - horizontal split
    Rect bottomCell = cell(2, 1);
    canvas.drawRect(
      Rect.fromLTWH(bottomCell.left, bottomCell.top, bottomCell.width, bottomCell.height / 2),
      main,
    );
    canvas.drawRect(
      Rect.fromLTWH(bottomCell.left, bottomCell.top + bottomCell.height / 2, bottomCell.width, bottomCell.height / 2),
      bg,
    );

    // Left rail (row 1, col 0) - vertical split
    Rect leftCell = cell(1, 0);
    canvas.drawRect(
      Rect.fromLTWH(leftCell.left, leftCell.top, leftCell.width / 2, leftCell.height),
      bg,
    );
    canvas.drawRect(
      Rect.fromLTWH(leftCell.left + leftCell.width / 2, leftCell.top, leftCell.width / 2, leftCell.height),
      main,
    );

    // Right rail (row 1, col 2) - vertical split
    Rect rightCell = cell(1, 2);
    canvas.drawRect(
      Rect.fromLTWH(rightCell.left, rightCell.top, rightCell.width / 2, rightCell.height),
      main,
    );
    canvas.drawRect(
      Rect.fromLTWH(rightCell.left + rightCell.width / 2, rightCell.top, rightCell.width / 2, rightCell.height),
      bg,
    );

    // Corner HSTs - main triangle points toward block center
    // Top-left: diagonal from top-right to bottom-left, main on bottom-right
    Rect tlCell = cell(0, 0);
    Path tlPath = Path()
      ..moveTo(tlCell.right, tlCell.top)
      ..lineTo(tlCell.right, tlCell.bottom)
      ..lineTo(tlCell.left, tlCell.bottom)
      ..close();
    canvas.drawPath(tlPath, main);

    // Top-right: diagonal from top-left to bottom-right, main on bottom-left
    Rect trCell = cell(0, 2);
    Path trPath = Path()
      ..moveTo(trCell.left, trCell.top)
      ..lineTo(trCell.left, trCell.bottom)
      ..lineTo(trCell.right, trCell.bottom)
      ..close();
    canvas.drawPath(trPath, main);

    // Bottom-left: diagonal from bottom-right to top-left, main on top-right
    Rect blCell = cell(2, 0);
    Path blPath = Path()
      ..moveTo(blCell.right, blCell.bottom)
      ..lineTo(blCell.right, blCell.top)
      ..lineTo(blCell.left, blCell.top)
      ..close();
    canvas.drawPath(blPath, main);

    // Bottom-right: diagonal from bottom-left to top-right, main on top-left
    Rect brCell = cell(2, 2);
    Path brPath = Path()
      ..moveTo(brCell.left, brCell.bottom)
      ..lineTo(brCell.left, brCell.top)
      ..lineTo(brCell.right, brCell.top)
      ..close();
    canvas.drawPath(brPath, main);

    // Draw grid lines
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        canvas.drawRect(cell(r, c), border);
      }
    }
  }

  // ===========================
  //  Ohio Star Painter
  // ===========================
  //
  // Traditional Ohio Star layout (3x3 grid):
  //
  //   [bg corner][QST star pt][bg corner]
  //   [QST star ][main center][QST star ]
  //   [bg corner][QST star pt][bg corner]
  //
  // Each QST (quarter-square triangle) cell contains 4 triangles.
  // Two opposite triangles are main (forming star points toward center).
  // Two opposite triangles are background.
  //
  void _paintOhioStar(Canvas canvas, Rect rect) {
    final double cw = rect.width / 3;
    final double ch = rect.height / 3;

    final Paint bg = Paint()..color = backgroundColor;
    final Paint main = Paint()..color = mainColor;
    final Paint border = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    Rect cell(int r, int c) {
      return Rect.fromLTWH(rect.left + c * cw, rect.top + r * ch, cw, ch);
    }

    // Fill background
    canvas.drawRect(rect, bg);

    // Center square (main)
    canvas.drawRect(cell(1, 1), main);

    // QST cells - each has 4 triangles meeting at center
    // Star points (main) point toward block center
    
    // Top QST (row 0, col 1) - star points go down (toward center)
    Rect topCell = cell(0, 1);
    // Left triangle (background)
    Path topLeft = Path()
      ..moveTo(topCell.left, topCell.top)
      ..lineTo(topCell.center.dx, topCell.center.dy)
      ..lineTo(topCell.left, topCell.bottom)
      ..close();
    canvas.drawPath(topLeft, bg);
    // Right triangle (background)
    Path topRight = Path()
      ..moveTo(topCell.right, topCell.top)
      ..lineTo(topCell.center.dx, topCell.center.dy)
      ..lineTo(topCell.right, topCell.bottom)
      ..close();
    canvas.drawPath(topRight, bg);
    // Top triangle (background)
    Path topTop = Path()
      ..moveTo(topCell.left, topCell.top)
      ..lineTo(topCell.right, topCell.top)
      ..lineTo(topCell.center.dx, topCell.center.dy)
      ..close();
    canvas.drawPath(topTop, bg);
    // Bottom triangle (main - star point)
    Path topBottom = Path()
      ..moveTo(topCell.left, topCell.bottom)
      ..lineTo(topCell.right, topCell.bottom)
      ..lineTo(topCell.center.dx, topCell.center.dy)
      ..close();
    canvas.drawPath(topBottom, main);

    // Bottom QST (row 2, col 1) - star points go up (toward center)
    Rect bottomCell = cell(2, 1);
    // Top triangle (main - star point)
    Path bottomTop = Path()
      ..moveTo(bottomCell.left, bottomCell.top)
      ..lineTo(bottomCell.right, bottomCell.top)
      ..lineTo(bottomCell.center.dx, bottomCell.center.dy)
      ..close();
    canvas.drawPath(bottomTop, main);
    // Bottom triangle (background)
    Path bottomBottom = Path()
      ..moveTo(bottomCell.left, bottomCell.bottom)
      ..lineTo(bottomCell.right, bottomCell.bottom)
      ..lineTo(bottomCell.center.dx, bottomCell.center.dy)
      ..close();
    canvas.drawPath(bottomBottom, bg);

    // Left QST (row 1, col 0) - star points go right (toward center)
    Rect leftCell = cell(1, 0);
    // Right triangle (main - star point)
    Path leftRight = Path()
      ..moveTo(leftCell.right, leftCell.top)
      ..lineTo(leftCell.right, leftCell.bottom)
      ..lineTo(leftCell.center.dx, leftCell.center.dy)
      ..close();
    canvas.drawPath(leftRight, main);
    // Left triangle (background)
    Path leftLeft = Path()
      ..moveTo(leftCell.left, leftCell.top)
      ..lineTo(leftCell.left, leftCell.bottom)
      ..lineTo(leftCell.center.dx, leftCell.center.dy)
      ..close();
    canvas.drawPath(leftLeft, bg);

    // Right QST (row 1, col 2) - star points go left (toward center)
    Rect rightCell = cell(1, 2);
    // Left triangle (main - star point)
    Path rightLeft = Path()
      ..moveTo(rightCell.left, rightCell.top)
      ..lineTo(rightCell.left, rightCell.bottom)
      ..lineTo(rightCell.center.dx, rightCell.center.dy)
      ..close();
    canvas.drawPath(rightLeft, main);
    // Right triangle (background)
    Path rightRight = Path()
      ..moveTo(rightCell.right, rightCell.top)
      ..lineTo(rightCell.right, rightCell.bottom)
      ..lineTo(rightCell.center.dx, rightCell.center.dy)
      ..close();
    canvas.drawPath(rightRight, bg);

    // Draw grid lines
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        canvas.drawRect(cell(r, c), border);
      }
    }
    
    // Draw diagonals in QST cells
    // Top cell
    canvas.drawLine(Offset(topCell.left, topCell.top), Offset(topCell.right, topCell.bottom), border);
    canvas.drawLine(Offset(topCell.right, topCell.top), Offset(topCell.left, topCell.bottom), border);
    // Bottom cell
    canvas.drawLine(Offset(bottomCell.left, bottomCell.top), Offset(bottomCell.right, bottomCell.bottom), border);
    canvas.drawLine(Offset(bottomCell.right, bottomCell.top), Offset(bottomCell.left, bottomCell.bottom), border);
    // Left cell
    canvas.drawLine(Offset(leftCell.left, leftCell.top), Offset(leftCell.right, leftCell.bottom), border);
    canvas.drawLine(Offset(leftCell.right, leftCell.top), Offset(leftCell.left, leftCell.bottom), border);
    // Right cell
    canvas.drawLine(Offset(rightCell.left, rightCell.top), Offset(rightCell.right, rightCell.bottom), border);
    canvas.drawLine(Offset(rightCell.right, rightCell.top), Offset(rightCell.left, rightCell.bottom), border);
  }

  // ===========================
  //  Pinwheel Painter
  // ===========================
  void _paintPinwheel(Canvas canvas, Rect rect) {
    final Paint bg = Paint()..color = backgroundColor;
    final Paint main = Paint()..color = mainColor;
    final Paint border = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final double hw = rect.width / 2;
    final double hh = rect.height / 2;

    canvas.drawRect(rect, bg);

    // Four triangles spinning around center
    // Top-left: triangle pointing right
    Path tl = Path()
      ..moveTo(rect.left, rect.top)
      ..lineTo(rect.left + hw, rect.top)
      ..lineTo(rect.left + hw, rect.top + hh)
      ..close();
    canvas.drawPath(tl, main);

    // Top-right: triangle pointing down
    Path tr = Path()
      ..moveTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.top + hh)
      ..lineTo(rect.left + hw, rect.top + hh)
      ..close();
    canvas.drawPath(tr, main);

    // Bottom-right: triangle pointing left
    Path br = Path()
      ..moveTo(rect.right, rect.bottom)
      ..lineTo(rect.left + hw, rect.bottom)
      ..lineTo(rect.left + hw, rect.top + hh)
      ..close();
    canvas.drawPath(br, main);

    // Bottom-left: triangle pointing up
    Path bl = Path()
      ..moveTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.top + hh)
      ..lineTo(rect.left + hw, rect.top + hh)
      ..close();
    canvas.drawPath(bl, main);

    canvas.drawRect(rect, border);
    canvas.drawLine(
      Offset(rect.left + hw, rect.top),
      Offset(rect.left + hw, rect.bottom),
      border,
    );
    canvas.drawLine(
      Offset(rect.left, rect.top + hh),
      Offset(rect.right, rect.top + hh),
      border,
    );
  }

  // ===========================
  //  Four Patch Painter
  // ===========================
  void _paintFourPatch(Canvas canvas, Rect rect) {
    final Paint bg = Paint()..color = backgroundColor;
    final Paint main = Paint()..color = mainColor;
    final Paint border = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final double hw = rect.width / 2;
    final double hh = rect.height / 2;

    // Top-left: main
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, hw, hh),
      main,
    );
    // Top-right: background
    canvas.drawRect(
      Rect.fromLTWH(rect.left + hw, rect.top, hw, hh),
      bg,
    );
    // Bottom-left: background
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top + hh, hw, hh),
      bg,
    );
    // Bottom-right: main
    canvas.drawRect(
      Rect.fromLTWH(rect.left + hw, rect.top + hh, hw, hh),
      main,
    );

    canvas.drawRect(rect, border);
    canvas.drawLine(
      Offset(rect.left + hw, rect.top),
      Offset(rect.left + hw, rect.bottom),
      border,
    );
    canvas.drawLine(
      Offset(rect.left, rect.top + hh),
      Offset(rect.right, rect.top + hh),
      border,
    );
  }

  // ===========================
  //  Rail Fence Painter
  // ===========================
  void _paintRailFence(Canvas canvas, Rect rect) {
    final Paint bg = Paint()..color = backgroundColor;
    final Paint main = Paint()..color = mainColor;
    final Paint border = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final double stripW = rect.width / 3;

    // Three vertical strips: main, background, main
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, stripW, rect.height),
      main,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left + stripW, rect.top, stripW, rect.height),
      bg,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left + 2 * stripW, rect.top, stripW, rect.height),
      main,
    );

    canvas.drawRect(rect, border);
    canvas.drawLine(
      Offset(rect.left + stripW, rect.top),
      Offset(rect.left + stripW, rect.bottom),
      border,
    );
    canvas.drawLine(
      Offset(rect.left + 2 * stripW, rect.top),
      Offset(rect.left + 2 * stripW, rect.bottom),
      border,
    );
  }

  // ===========================
  //  Log Cabin Painter
  // ===========================
  void _paintLogCabin(Canvas canvas, Rect rect) {
    final Paint bg = Paint()..color = backgroundColor;
    final Paint main = Paint()..color = mainColor;
    final Paint border = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Fill with background first
    canvas.drawRect(rect, bg);

    final double unit = rect.width / 5;

    // Dark side (main) - right and bottom
    // Right outer strip
    canvas.drawRect(
      Rect.fromLTWH(rect.left + 4 * unit, rect.top, unit, rect.height),
      main,
    );
    // Bottom outer strip
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top + 4 * unit, 4 * unit, unit),
      main,
    );
    // Right inner strip
    canvas.drawRect(
      Rect.fromLTWH(rect.left + 3 * unit, rect.top + unit, unit, 3 * unit),
      main,
    );
    // Bottom inner strip
    canvas.drawRect(
      Rect.fromLTWH(rect.left + unit, rect.top + 3 * unit, 2 * unit, unit),
      main,
    );

    // Center square (main - traditionally red)
    canvas.drawRect(
      Rect.fromLTWH(rect.left + 2 * unit, rect.top + 2 * unit, unit, unit),
      main,
    );

    canvas.drawRect(rect, border);
  }

  // ===========================
  //  Sawtooth Star Painter
  // ===========================
  void _paintSawtoothStar(Canvas canvas, Rect rect) {
    final double cw = rect.width / 3;
    final double ch = rect.height / 3;

    final Paint bg = Paint()..color = backgroundColor;
    final Paint main = Paint()..color = mainColor;
    final Paint border = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    Rect cell(int r, int c) {
      return Rect.fromLTWH(rect.left + c * cw, rect.top + r * ch, cw, ch);
    }

    canvas.drawRect(rect, bg);

    // Center
    canvas.drawRect(cell(1, 1), main);

    // Star points (HST style - triangles pointing outward)
    // Top
    Rect top = cell(0, 1);
    Path topPath = Path()
      ..moveTo(top.center.dx, top.bottom)
      ..lineTo(top.left, top.top)
      ..lineTo(top.right, top.top)
      ..close();
    canvas.drawPath(topPath, main);

    // Bottom
    Rect bottom = cell(2, 1);
    Path bottomPath = Path()
      ..moveTo(bottom.center.dx, bottom.top)
      ..lineTo(bottom.left, bottom.bottom)
      ..lineTo(bottom.right, bottom.bottom)
      ..close();
    canvas.drawPath(bottomPath, main);

    // Left
    Rect left = cell(1, 0);
    Path leftPath = Path()
      ..moveTo(left.right, left.center.dy)
      ..lineTo(left.left, left.top)
      ..lineTo(left.left, left.bottom)
      ..close();
    canvas.drawPath(leftPath, main);

    // Right
    Rect right = cell(1, 2);
    Path rightPath = Path()
      ..moveTo(right.left, right.center.dy)
      ..lineTo(right.right, right.top)
      ..lineTo(right.right, right.bottom)
      ..close();
    canvas.drawPath(rightPath, main);

    // Draw grid
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        canvas.drawRect(cell(r, c), border);
      }
    }
  }

  // ===========================
  //  Flying Geese Painter
  // ===========================
  void _paintFlyingGeese(Canvas canvas, Rect rect) {
    final Paint bg = Paint()..color = backgroundColor;
    final Paint main = Paint()..color = mainColor;
    final Paint border = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawRect(rect, bg);

    final double gooseH = rect.height / 4;

    for (int i = 0; i < 4; i++) {
      double top = rect.top + i * gooseH;
      Rect gooseRect = Rect.fromLTWH(rect.left, top, rect.width, gooseH);

      // Draw the goose (triangle pointing up)
      Path goose = Path()
        ..moveTo(gooseRect.center.dx, gooseRect.top)
        ..lineTo(gooseRect.left, gooseRect.bottom)
        ..lineTo(gooseRect.right, gooseRect.bottom)
        ..close();
      canvas.drawPath(goose, main);
      canvas.drawRect(gooseRect, border);
    }
  }

  // ===========================
  //  Snowball Painter
  // ===========================
  void _paintSnowball(Canvas canvas, Rect rect) {
    final Paint bg = Paint()..color = backgroundColor;
    final Paint main = Paint()..color = mainColor;
    final Paint border = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Main square
    canvas.drawRect(rect, main);

    final double corner = rect.width * 0.25;

    // Cut corners with background triangles
    // Top-left
    Path tl = Path()
      ..moveTo(rect.left, rect.top)
      ..lineTo(rect.left + corner, rect.top)
      ..lineTo(rect.left, rect.top + corner)
      ..close();
    canvas.drawPath(tl, bg);

    // Top-right
    Path tr = Path()
      ..moveTo(rect.right, rect.top)
      ..lineTo(rect.right - corner, rect.top)
      ..lineTo(rect.right, rect.top + corner)
      ..close();
    canvas.drawPath(tr, bg);

    // Bottom-left
    Path bl = Path()
      ..moveTo(rect.left, rect.bottom)
      ..lineTo(rect.left + corner, rect.bottom)
      ..lineTo(rect.left, rect.bottom - corner)
      ..close();
    canvas.drawPath(bl, bg);

    // Bottom-right
    Path br = Path()
      ..moveTo(rect.right, rect.bottom)
      ..lineTo(rect.right - corner, rect.bottom)
      ..lineTo(rect.right, rect.bottom - corner)
      ..close();
    canvas.drawPath(br, bg);

    canvas.drawRect(rect, border);
  }

  // ===========================
  //  Hourglass Painter
  // ===========================
  void _paintHourglass(Canvas canvas, Rect rect) {
    final Paint bg = Paint()..color = backgroundColor;
    final Paint main = Paint()..color = mainColor;
    final Paint border = Paint()
      ..color = const Color(0xFF000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawRect(rect, bg);

    // Two triangles forming hourglass shape
    // Top triangle (pointing down)
    Path top = Path()
      ..moveTo(rect.left, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.center.dx, rect.center.dy)
      ..close();
    canvas.drawPath(top, main);

    // Bottom triangle (pointing up)
    Path bottom = Path()
      ..moveTo(rect.left, rect.bottom)
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.center.dx, rect.center.dy)
      ..close();
    canvas.drawPath(bottom, main);

    canvas.drawRect(rect, border);
    // Diagonal lines
    canvas.drawLine(
      Offset(rect.left, rect.top),
      Offset(rect.right, rect.bottom),
      border,
    );
    canvas.drawLine(
      Offset(rect.right, rect.top),
      Offset(rect.left, rect.bottom),
      border,
    );
  }

  @override
  bool shouldRepaint(covariant BlockPreviewPainter oldDelegate) {
    return oldDelegate.block.id != block.id ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.mainColor != mainColor;
  }
}
