import 'dart:convert';
import 'dart:io';
//import 'dart:typed_data';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:employee_system/global_data.dart';
import 'package:exif/exif.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

class BillPaymentPage extends StatefulWidget {
  const BillPaymentPage({super.key});

  @override
  State<BillPaymentPage> createState() => _BillPaymentPageState();
}

class _BillPaymentPageState extends State<BillPaymentPage> {
  static const String _createBillUrl =
      'http://124.43.209.65:8001/electric-bills/create';
  static const String _uploadImageUrl =
      'http://124.43.209.65:8001/electric-bills/upload-image';
  static const int _maxImageSizeBytes = 800 * 1024;

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final TextEditingController _accountNoController = TextEditingController();
  final TextEditingController _branchController = TextEditingController();
  final TextEditingController _lastMonthBillController =
      TextEditingController();
  final TextEditingController _outstandingAmountController =
      TextEditingController();
  final TextEditingController _meterReadFromUnitController =
      TextEditingController();
  final TextEditingController _meterReadToUnitController =
      TextEditingController();
  final TextEditingController _unitDaysController = TextEditingController();
  final TextEditingController _unitsController = TextEditingController();
  final TextEditingController _chargeAmountController = TextEditingController();
  final TextEditingController _sscLevyController = TextEditingController();
  final TextEditingController _totalWithTaxController = TextEditingController();
  final TextEditingController _totalAmountController = TextEditingController();

  final List<XFile> _supportingImages = <XFile>[];

  String _selectedBillLabel = 'Water Bill';
  String billType = 'W';
  bool _isSubmitting = false;

  DateTime? _billMonth;
  DateTime? _outstandingAmountDate;
  DateTime? _meterReadFromDate;
  DateTime? _meterReadToDate;

  String? _deviceMake;
  String? _deviceModel;
  String? _deviceDescriptor;

  @override
  void initState() {
    super.initState();
    _branchController.text = _defaultBranch;
    _loadDeviceDetails();
  }

  @override
  void dispose() {
    _accountNoController.dispose();
    _branchController.dispose();
    _lastMonthBillController.dispose();
    _outstandingAmountController.dispose();
    _meterReadFromUnitController.dispose();
    _meterReadToUnitController.dispose();
    _unitDaysController.dispose();
    _unitsController.dispose();
    _chargeAmountController.dispose();
    _sscLevyController.dispose();
    _totalWithTaxController.dispose();
    _totalAmountController.dispose();
    super.dispose();
  }

  String get _defaultBranch {
    final branch = (location ?? '').trim();
    return branch.isEmpty ? 'HEAD OFFICE' : branch;
  }

  String get _apiUsername => (username ?? '').trim();

  String get _uploadedUser {
    final displayUser = (firstName ?? username ?? 'Unknown').trim();
    return displayUser.isEmpty ? 'UNKNOWN' : displayUser.toUpperCase();
  }

  String get _branchValue {
    final branch = _branchController.text.trim();
    return branch.isEmpty ? _defaultBranch : branch;
  }

  String get _chargeLabel =>
      billType == 'E' ? 'Charge for Electricity' : 'Charge for Water';

  String get _unitHint => billType == 'E' ? 'kWh' : 'm³';

  Future<void> _loadDeviceDetails() async {
    final plugin = DeviceInfoPlugin();
    try {
      if (Platform.isAndroid) {
        final info = await plugin.androidInfo;
        if (!mounted) return;
        setState(() {
          _deviceMake = info.manufacturer;
          _deviceModel = info.model;
          _deviceDescriptor = '${info.device} ${info.product}'.trim();
        });
        return;
      }

      if (Platform.isIOS) {
        final info = await plugin.iosInfo;
        if (!mounted) return;
        setState(() {
          _deviceMake = 'Apple';
          _deviceModel = info.utsname.machine;
          _deviceDescriptor = '${info.model} ${info.name}'.trim();
        });
      }
    } catch (_) {}
  }

  Future<void> _selectBillMonth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _billMonth ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Select Bill Month',
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked == null) return;
    setState(() {
      _billMonth = DateTime(picked.year, picked.month);
    });
  }

  Future<void> _selectDate({
    required DateTime? currentValue,
    required ValueChanged<DateTime> onSelected,
    required String helpText,
  }) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: currentValue ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: helpText,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked != null) onSelected(picked);
  }

  Future<void> _showImageSourcePicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFB9D8E6),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Attach Supporting Document',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0B6F88),
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE7F7FB),
                    child: Icon(Icons.camera_alt_outlined),
                  ),
                  title: const Text('Use Camera'),
                  subtitle: const Text('Capture and add one image at a time'),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await _pickFromCamera();
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE7F7FB),
                    child: Icon(Icons.photo_library_outlined),
                  ),
                  title: const Text('Choose from Gallery'),
                  subtitle: const Text('Select multiple images'),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await _pickFromGallery();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickFromCamera() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (image != null) await _addImages(<XFile>[image]);
    } catch (error) {
      _showSnackBar('Unable to open camera: $error');
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final images = await _picker.pickMultiImage(imageQuality: 85);
      if (images.isNotEmpty) await _addImages(images);
    } catch (error) {
      _showSnackBar('Unable to open gallery: $error');
    }
  }

  Future<void> _addImages(List<XFile> images) async {
    final existingPaths = _supportingImages.map((file) => file.path).toSet();
    final newImages = <XFile>[];

    for (final file in images) {
      if (existingPaths.contains(file.path)) continue;
      newImages.add(file);
    }

    if (newImages.isEmpty) return;
    setState(() {
      _supportingImages.addAll(newImages);
    });
  }

  void _removeImage(XFile file) {
    setState(() {
      _supportingImages.removeWhere((item) => item.path == file.path);
    });
  }

  Future<void> _submitBill() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    if (_billMonth == null ||
        _outstandingAmountDate == null ||
        _meterReadFromDate == null ||
        _meterReadToDate == null) {
      _showSnackBar('Please complete all date fields.');
      return;
    }

    if (_supportingImages.isEmpty) {
      _showSnackBar('Attach at least one supporting document.');
      return;
    }

    if (_apiUsername.isEmpty) {
      _showSnackBar('Username is unavailable. Please log in again.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final payload = _buildCreatePayload();
      print('--- BILL SUBMISSION START ---');
      print('URL: $_createBillUrl');
      print('Payload: ${jsonEncode(payload)}');

      final createResponse = await http.post(
        Uri.parse(_createBillUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      print('Response Status: ${createResponse.statusCode}');
      print('Response Body: ${createResponse.body}');

      if (createResponse.statusCode < 200 || createResponse.statusCode >= 300) {
        print('Error: Bill creation failed.');
        throw Exception(
          'Bill creation failed (${createResponse.statusCode}): ${createResponse.body}',
        );
      }

      final billId = _extractBillId(createResponse);
      if (billId == null) {
        throw Exception(
          'The bill was submitted, but the API did not return a bill ID.',
        );
      }

      final failedUploads = <String>[];
      print('Total images to upload: ${_supportingImages.length}');
      for (int i = 0; i < _supportingImages.length; i++) {
        final image = _supportingImages[i];
        try {
          print(
            'Uploading image ${i + 1}/${_supportingImages.length}: ${_displayName(image)}',
          );
          await _uploadSupportingDocument(billId: billId, image: image);
          print('Upload success: ${_displayName(image)}');
        } catch (error) {
          print('Upload failed: ${_displayName(image)} - $error');
          failedUploads.add('${_displayName(image)}: $error');
        }
      }
      print('--- BILL SUBMISSION END ---');

      if (!mounted) return;

      if (failedUploads.isEmpty) {
        _showSnackBar(
          'Bill submitted successfully. ${_supportingImages.length} document(s) uploaded.',
        );
        _resetForm();
        return;
      }

      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Partial Upload'),
          content: Text(
            'Bill ID $billId was created, but some documents failed to upload.\n\n${failedUploads.join('\n')}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (error) {
      print('SUBMISSION EXCEPTION: $error');
      if (mounted) {
        _showSnackBar(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Map<String, dynamic> _buildCreatePayload() {
    final chargeValue = _parseAmount(_chargeAmountController.text);
    return <String, dynamic>{
      'accNo': _accountNoController.text.trim(),
      'billMonth': DateFormat('yyyy-MM').format(_billMonth!),
      'billType': billType,
      'branch': _branchValue,
      'chargeElectric': chargeValue,
      'chargeWater': chargeValue,
      'lastMonthBillAmt': _parseAmount(_lastMonthBillController.text),
      'meterReadFromDate': _formatApiDate(_meterReadFromDate!),
      'meterReadFromUnit': _parseWholeNumber(_meterReadFromUnitController.text),
      'meterReadToDate': _formatApiDate(_meterReadToDate!),
      'meterReadToUnit': _parseWholeNumber(_meterReadToUnitController.text),
      'outstandingAmt': _parseAmount(_outstandingAmountController.text),
      'outstandingAmtDate': _formatApiDate(_outstandingAmountDate!),
      'sscLevy': _parseAmount(_sscLevyController.text),
      'totalAmount': _parseAmount(_totalAmountController.text),
      'totalTax': _parseAmount(_totalWithTaxController.text),
      'unitDays': _parseWholeNumber(_unitDaysController.text),
      'units': _parseWholeNumber(_unitsController.text),
      'username': _apiUsername,
    };
  }

  int? _extractBillId(http.Response response) {
    final headerId =
        _parseId(response.headers['billid']) ??
        _parseId(response.headers['bill-id']) ??
        _parseId(response.headers['location']);
    if (headerId != null) return headerId;

    final body = response.body.trim();
    if (body.isEmpty) return null;

    final directId = _parseId(body);
    if (directId != null) return directId;

    try {
      return _findId(jsonDecode(body));
    } catch (_) {
      return null;
    }
  }

  int? _findId(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return _parseId(value);
    if (value is List) {
      for (final item in value) {
        final id = _findId(item);
        if (id != null) return id;
      }
      return null;
    }
    if (value is Map) {
      for (final key in ['id', 'billId', 'billid']) {
        final id = _findId(value[key]);
        if (id != null) return id;
      }
      for (final key in ['data', 'result', 'content']) {
        final id = _findId(value[key]);
        if (id != null) return id;
      }
    }
    return null;
  }

  int? _parseId(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final direct = int.tryParse(raw.trim());
    if (direct != null) return direct;
    final match = RegExp(r'(\d+)(?!.*\d)').firstMatch(raw);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  Future<void> _uploadSupportingDocument({
    required int billId,
    required XFile image,
  }) async {
    String uploadPath = image.path;
    final size = await File(image.path).length();

    if (size > _maxImageSizeBytes) {
      final tempDir = await getTemporaryDirectory();
      final targetPath =
          '${tempDir.path}${Platform.pathSeparator}${DateTime.now().millisecondsSinceEpoch}.jpg';

      final result = await FlutterImageCompress.compressAndGetFile(
        image.path,
        targetPath,
        quality: 80,
        minWidth: 1920,
        minHeight: 1080,
      );

      if (result != null) {
        uploadPath = result.path;
      }
    }

    final tagFile = await _createTagFile(image);
    final uploadUri = Uri.parse(_uploadImageUrl).replace(
      queryParameters: <String, String>{
        'billId': billId.toString(),
        'billMonth': DateFormat('yyyy-MM').format(_billMonth!),
        'billType': billType,
        'branch': _branchValue,
        'user': _apiUsername,
      },
    );

    print('--- IMAGE UPLOAD START ---');
    print('Upload URL: $uploadUri');
    print('File Path: $uploadPath');

    final request = http.MultipartRequest('POST', uploadUri);

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        uploadPath,
        filename: _displayName(image),
      ),
    );
    request.files.add(
      await http.MultipartFile.fromPath(
        'tagFile',
        tagFile.path,
        filename: '${_displayNameWithoutExtension(image)}_tag.txt',
      ),
    );

    final streamedResponse = await request.send();
    final responseBody = await streamedResponse.stream.bytesToString();

    print('Upload Response Status: ${streamedResponse.statusCode}');
    print('Upload Response Body: $responseBody');

    if (streamedResponse.statusCode < 200 ||
        streamedResponse.statusCode >= 300) {
      print('Error: Image upload failed.');
      throw Exception(
        'Upload failed (${streamedResponse.statusCode}): $responseBody',
      );
    }
    print('--- IMAGE UPLOAD END ---');
  }

  Future<File> _createTagFile(XFile image) async {
    final tags = await _readExifData(image);
    final imageDate = await _resolveImageCreatedDate(image, tags);
    final editedDate = await _resolveEditedDate(image);
    final tagContent = [
      'File Tag',
      '',
      'Camera Make : ${_prefer(tags['Image Make'], _deviceMake)}',
      'Camera Model : ${_prefer(tags['Image Model'], _deviceModel)}',
      'Flash using : ${_prefer(tags['EXIF Flash'], 'Unknown')}',
      'Date/Time photo taken : ${_prefer(tags['EXIF DateTimeOriginal'], imageDate)}',
      'Image Created Date : ${_prefer(tags['Image DateTime'], imageDate)}',
      'Edited Date : $editedDate',
      'Edited Software : ${_prefer(tags['Image Software'], '')}',
      'Device : ${_prefer(_deviceDescriptor, 'null null')}',
      'Uploaded User : $_uploadedUser',
      'Uploaded Branch : ${_branchValue.toUpperCase()}',
    ].join('\n');

    final tempDir = await getTemporaryDirectory();
    final file = File(
      '${tempDir.path}${Platform.pathSeparator}${_displayNameWithoutExtension(image)}_tag.txt',
    );
    await file.writeAsString(tagContent);
    return file;
  }

  Future<Map<String, String>> _readExifData(XFile image) async {
    try {
      final exifData = await readExifFromBytes(await image.readAsBytes());
      return exifData.map(
        (key, value) => MapEntry(key, value.printable.trim()),
      );
    } catch (_) {
      return <String, String>{};
    }
  }

  Future<String> _resolveImageCreatedDate(
    XFile image,
    Map<String, String> tags,
  ) async {
    final exifDate = _firstNonEmpty([
      tags['EXIF DateTimeOriginal'],
      tags['EXIF DateTimeDigitized'],
      tags['Image DateTime'],
    ]);
    if (exifDate != null) return exifDate;
    final stat = await File(image.path).stat();
    return DateFormat('yyyy:MM:dd HH:mm:ss').format(stat.modified);
  }

  Future<String> _resolveEditedDate(XFile image) async {
    final stat = await File(image.path).stat();
    return DateFormat('yyyy-MMM-dd HH:mm:ss').format(stat.modified);
  }

  String _prefer(String? primary, String? fallback) {
    final value = _firstNonEmpty([primary, fallback]);
    return value ?? '';
  }

  String? _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }

  num _parseAmount(String value) {
    final number = double.parse(value.replaceAll(',', '').trim());
    return number == number.roundToDouble() ? number.toInt() : number;
  }

  int _parseWholeNumber(String value) {
    return int.parse(value.replaceAll(',', '').trim());
  }

  String _formatApiDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  String _displayName(XFile image) {
    final path = image.path.split(RegExp(r'[\\/]'));
    return path.isEmpty ? 'image.jpg' : path.last;
  }

  String _displayNameWithoutExtension(XFile image) {
    final name = _displayName(image);
    final index = name.lastIndexOf('.');
    return index <= 0 ? name : name.substring(0, index);
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _accountNoController.clear();
    _branchController.text = _defaultBranch;
    _lastMonthBillController.clear();
    _outstandingAmountController.clear();
    _meterReadFromUnitController.clear();
    _meterReadToUnitController.clear();
    _unitDaysController.clear();
    _unitsController.clear();
    _chargeAmountController.clear();
    _sscLevyController.clear();
    _totalWithTaxController.clear();
    _totalAmountController.clear();
    setState(() {
      _selectedBillLabel = 'Water Bill';
      billType = 'W';
      _billMonth = null;
      _outstandingAmountDate = null;
      _meterReadFromDate = null;
      _meterReadToDate = null;
      _supportingImages.clear();
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    return null;
  }

  String? _numberValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    if (double.tryParse(value.replaceAll(',', '').trim()) == null) {
      return 'Enter a valid number';
    }
    return null;
  }

  String? _wholeNumberValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    if (int.tryParse(value.replaceAll(',', '').trim()) == null) {
      return 'Enter a whole number';
    }
    return null;
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF7693A2),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          readOnly: readOnly,
          enableInteractiveSelection: !readOnly,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF1E4D63),
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.poppins(
              color: const Color(0xFFAAC3D0),
              fontWeight: FontWeight.w500,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFD7EAF1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Color(0xFF11A8C9),
                width: 1.4,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF11A8C9);
    const accentDark = Color(0xFF0B7C96);
    const pageTint = Color(0xFFEAF8FF);
    // final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: pageTint,
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        backgroundColor: accent,
        foregroundColor: Colors.white,
        title: Text(
          'Bill Submission Form',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF11A8C9), Color(0xFFEAF8FF)],
            stops: [0.0, 0.34],
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedBillLabel,
                            isExpanded: true,
                            dropdownColor: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            iconEnabledColor: Colors.white,
                            style: GoogleFonts.poppins(
                              color: const Color.fromARGB(255, 0, 0, 0),
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Water Bill',
                                child: Text('Water Bill'),
                              ),
                              DropdownMenuItem(
                                value: 'Electricity Bill',
                                child: Text('Electricity Bill'),
                              ),
                            ],
                            onChanged: _isSubmitting
                                ? null
                                : (value) {
                                    if (value == null) return;
                                    setState(() {
                                      _selectedBillLabel = value;
                                      billType = value == 'Electricity Bill'
                                          ? 'E'
                                          : 'W';
                                    });
                                  },
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _InfoChip(
                              icon: Icons.account_circle_outlined,
                              label: _apiUsername.isEmpty
                                  ? 'Guest'
                                  : _apiUsername,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _InfoChip(
                              icon: Icons.apartment_outlined,
                              label: _branchValue,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: pageTint,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 20, 14, 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SectionTitle(title: 'Account Info', color: accent),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  controller: _accountNoController,
                                  label: 'Account No',
                                  hint: 'e.g. 0012345',
                                  keyboardType: TextInputType.number,
                                  validator: _requiredValidator,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _DateSelectionField(
                                  label: 'Bill Month',
                                  value: _billMonth == null
                                      ? ''
                                      : DateFormat(
                                          'yyyy-MM',
                                        ).format(_billMonth!),
                                  placeholder: 'yyyy-mm',
                                  onTap: _selectBillMonth,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildTextField(
                            controller: _branchController,
                            label: 'Branch',
                            hint: 'HEAD OFFICE',
                            validator: _requiredValidator,
                            readOnly: true,
                          ),
                          const SizedBox(height: 20),
                          _SectionTitle(title: 'Bill Summary', color: accent),
                          const SizedBox(height: 14),
                          _buildTextField(
                            controller: _lastMonthBillController,
                            label: 'Last Month Bill (Amount)',
                            hint: 'Rs. 0.00',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: _numberValidator,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _DateSelectionField(
                                  label: 'Outstanding Date',
                                  value: _outstandingAmountDate == null
                                      ? ''
                                      : DateFormat(
                                          'MM/dd/yyyy',
                                        ).format(_outstandingAmountDate!),
                                  placeholder: 'mm/dd/yyyy',
                                  onTap: () => _selectDate(
                                    currentValue: _outstandingAmountDate,
                                    helpText: 'Select Outstanding Date',
                                    onSelected: (date) {
                                      setState(() {
                                        _outstandingAmountDate = date;
                                      });
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildTextField(
                                  controller: _outstandingAmountController,
                                  label: 'Outstanding Amount',
                                  hint: 'Rs. 0.00',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  validator: _numberValidator,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _SectionTitle(title: 'Meter Reading', color: accent),
                          const SizedBox(height: 14),
                          _ReadingCard(
                            title: 'Meter Read From',
                            icon: Icons.receipt_long_outlined,
                            child: Row(
                              children: [
                                Expanded(
                                  child: _DateSelectionField(
                                    label: 'Date',
                                    value: _meterReadFromDate == null
                                        ? ''
                                        : DateFormat(
                                            'MM/dd/yyyy',
                                          ).format(_meterReadFromDate!),
                                    placeholder: 'mm/dd/yyyy',
                                    onTap: () => _selectDate(
                                      currentValue: _meterReadFromDate,
                                      helpText: 'Select Meter Read From Date',
                                      onSelected: (date) {
                                        setState(() {
                                          _meterReadFromDate = date;
                                        });
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildTextField(
                                    controller: _meterReadFromUnitController,
                                    label: 'Reading',
                                    hint: '0000',
                                    keyboardType: TextInputType.number,
                                    validator: _wholeNumberValidator,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _ReadingCard(
                            title: 'Meter Read To',
                            icon: Icons.receipt_long_outlined,
                            child: Row(
                              children: [
                                Expanded(
                                  child: _DateSelectionField(
                                    label: 'Date',
                                    value: _meterReadToDate == null
                                        ? ''
                                        : DateFormat(
                                            'MM/dd/yyyy',
                                          ).format(_meterReadToDate!),
                                    placeholder: 'mm/dd/yyyy',
                                    onTap: () => _selectDate(
                                      currentValue: _meterReadToDate,
                                      helpText: 'Select Meter Read To Date',
                                      onSelected: (date) {
                                        setState(() {
                                          _meterReadToDate = date;
                                        });
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildTextField(
                                    controller: _meterReadToUnitController,
                                    label: 'Reading',
                                    hint: '0000',
                                    keyboardType: TextInputType.number,
                                    validator: _wholeNumberValidator,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  controller: _unitDaysController,
                                  label: 'Days',
                                  hint: '0',
                                  keyboardType: TextInputType.number,
                                  validator: _wholeNumberValidator,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildTextField(
                                  controller: _unitsController,
                                  label: 'Units',
                                  hint: _unitHint,
                                  keyboardType: TextInputType.number,
                                  validator: _wholeNumberValidator,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _SectionTitle(title: 'Charges', color: accent),
                          const SizedBox(height: 14),
                          _buildTextField(
                            controller: _chargeAmountController,
                            label: _chargeLabel,
                            hint: 'Rs. 0.00',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: _numberValidator,
                          ),
                          const SizedBox(height: 12),
                          _buildTextField(
                            controller: _sscLevyController,
                            label: 'S.S.C Levy',
                            hint: 'Rs. 0.00',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: _numberValidator,
                          ),
                          const SizedBox(height: 12),
                          _buildTextField(
                            controller: _totalWithTaxController,
                            label: 'Total with Tax (Rs.)',
                            hint: 'Rs. 0.00',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: _numberValidator,
                          ),
                          const SizedBox(height: 12),
                          _buildTextField(
                            controller: _totalAmountController,
                            label: 'Total Amount (Rs.)',
                            hint: 'Rs. 0.00',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: _numberValidator,
                          ),
                          const SizedBox(height: 20),
                          InkWell(
                            onTap: _isSubmitting
                                ? null
                                : _showImageSourcePicker,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 18,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: accent, width: 1.2),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.attach_file_rounded,
                                    color: accentDark,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Attach Supporting Document',
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w500,
                                        color: accentDark,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${_supportingImages.length} file(s)',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: accent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_supportingImages.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 104,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _supportingImages.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, index) {
                                  final file = _supportingImages[index];
                                  return Stack(
                                    children: [
                                      Container(
                                        width: 98,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFB7DDE8),
                                          ),
                                          image: DecorationImage(
                                            image: FileImage(File(file.path)),
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 6,
                                        right: 6,
                                        child: GestureDetector(
                                          onTap: _isSubmitting
                                              ? null
                                              : () => _removeImage(file),
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: const BoxDecoration(
                                              color: Colors.black54,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.close,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                          SizedBox(height: 24 + bottomInset),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _isSubmitting ? null : _submitBill,
                              style: ElevatedButton.styleFrom(
                                elevation: 0,
                                backgroundColor: accent,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                textStyle: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),

                              label: Text(
                                _isSubmitting ? 'Submitting...' : 'Submit Bill',
                              ),
                            ),
                          ),
                        ],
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.color});

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Container(height: 1.2, color: color.withOpacity(0.35))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            title.toUpperCase(),
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: color,
            ),
          ),
        ),
        Expanded(child: Container(height: 1.2, color: color.withOpacity(0.35))),
      ],
    );
  }
}

class _DateSelectionField extends StatelessWidget {
  const _DateSelectionField({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
  });

  final String label;
  final String value;
  final String placeholder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF7693A2),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD7EAF1)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value.isEmpty ? placeholder : value,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: value.isEmpty
                          ? const Color(0xFFAAC3D0)
                          : const Color(0xFF1E4D63),
                    ),
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: Color(0xFF567B8B),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ReadingCard extends StatelessWidget {
  const _ReadingCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12095C74),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: const Color(0xFFDF6C56)),
              const SizedBox(width: 6),
              Text(
                title.toUpperCase(),
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF35738B),
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.24)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
