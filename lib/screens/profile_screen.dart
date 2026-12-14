import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../config/app_theme.dart';
import '../models/member.dart';
import '../models/member_history.dart';
import '../services/api_service.dart';
import '../widgets/member_avatar.dart';

/// yellowdot/templates/member/profile.html 및 r15_addressbook 데이터 수정 요청 화면을 반영한
/// 내 정보 변경 + 사진 촬영/갤러리 선택 + 직장/주소 변경 이력(ydMemberHistory) 화면입니다.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _birthCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _jobCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  YdMember? _me;
  List<YdMemberHistory> _histories = [];
  String _memberMF = 'M';
  String _birthType = 'S';
  XFile? _pickedPhoto;
  Uint8List? _pickedPhotoBytes;
  bool _removePhoto = false;
  bool _isLoading = true;
  bool _isSaving = false;

  bool get _hasActivePhoto {
    if (_pickedPhotoBytes != null) return true;
    if (_removePhoto) return false;
    return (_me?.photoPath ?? '').trim().isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _birthCtrl.dispose();
    _addressCtrl.dispose();
    _companyCtrl.dispose();
    _jobCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.instance.fetchMyProfile();
      if (!mounted) return;
      final m = data.member;
      _me = m;
      _histories = data.histories;
      _nameCtrl.text = m.memberName;
      _phoneCtrl.text = m.phone;
      _emailCtrl.text = m.email;
      _birthCtrl.text = m.birthDate;
      _addressCtrl.text = m.address;
      _companyCtrl.text = m.companyName;
      _jobCtrl.text = m.jobTitle;
      _memberMF = m.memberMF;
      _birthType = m.birthType;
      _pickedPhoto = null;
      _pickedPhotoBytes = null;
      _removePhoto = false;
      setState(() => _isLoading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('프로필 조회 오류: $e')),
      );
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedPhoto = picked;
        _pickedPhotoBytes = bytes;
        _removePhoto = false;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      final label = source == ImageSource.camera ? '카메라' : '갤러리';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label를 사용할 수 없습니다. 권한을 확인해 주세요. (${e.message ?? e.code})')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('사진 선택 오류: $e')),
      );
    }
  }

  void _clearPhoto() {
    setState(() {
      _pickedPhoto = null;
      _pickedPhotoBytes = null;
      _removePhoto = true;
    });
  }

  Future<void> _showPhotoSourceSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                '프로필 사진 등록 / 변경',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.badgeBg,
                  child: Icon(Icons.camera_alt, color: AppColors.primaryInk),
                ),
                title: const Text('카메라로 사진 촬영'),
                subtitle: const Text('지금 바로 사진을 촬영하여 적용합니다.'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.badgeBg,
                  child: Icon(Icons.photo_library, color: AppColors.primaryInk),
                ),
                title: const Text('갤러리에서 사진 선택'),
                subtitle: const Text('기기에 저장된 사진 중 선택합니다.'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(ImageSource.gallery);
                },
              ),
              if (_hasActivePhoto)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.red.shade50,
                    child: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  ),
                  title: const Text(
                    '현재 사진 삭제',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _clearPhoto();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_me == null || _nameCtrl.text.trim().isEmpty) return;
    setState(() => _isSaving = true);
    try {
      final updated = _me!.copyWith(
        memberName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        memberMF: _memberMF,
        birthDate: _birthCtrl.text.trim(),
        birthType: _birthType,
        address: _addressCtrl.text.trim(),
        companyName: _companyCtrl.text.trim(),
        jobTitle: _jobCtrl.text.trim(),
      );
      await ApiService.instance.saveMyProfile(
        updated,
        photoFile: _pickedPhoto,
        removePhoto: _removePhoto,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('프로필이 저장되었습니다.')),
      );
      await _loadProfile();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('저장 실패: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildPhotoSection() {
    final hasPhoto = _hasActivePhoto;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            GestureDetector(
              onTap: _showPhotoSourceSheet,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  MemberAvatar(
                    memberNo: _removePhoto ? null : _me?.memberNo,
                    name: _nameCtrl.text.isNotEmpty
                        ? _nameCtrl.text
                        : (_me?.memberName ?? ''),
                    photoPath: _removePhoto ? null : _me?.photoPath,
                    previewBytes: _pickedPhotoBytes,
                    size: 96,
                    borderRadius: 24,
                  ),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.primaryInk,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: AppColors.yolkGold,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              hasPhoto
                  ? (_pickedPhoto != null
                      ? '새 사진이 선택되었습니다. 저장 버튼을 눌러 반영하세요.'
                      : '사진을 터치하거나 아래 버튼으로 변경할 수 있습니다.')
                  : '등록된 사진이 없습니다. 사진 촬영 또는 갤러리에서 선택해 주세요.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: hasPhoto ? Colors.grey.shade700 : AppColors.badgeText,
                fontWeight: hasPhoto ? FontWeight.normal : FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: const Text('사진 촬영'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('갤러리 선택'),
                ),
                if (hasPhoto)
                  TextButton.icon(
                    onPressed: _clearPhoto,
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                    label: const Text(
                      '사진 삭제',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('내 정보 변경 및 이력')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.yolkDark))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPhotoSection(),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: '성명 *'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: '연락처'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: '이메일'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _memberMF,
                            decoration: const InputDecoration(labelText: '성별'),
                            items: const [
                              DropdownMenuItem(value: 'M', child: Text('남성')),
                              DropdownMenuItem(value: 'F', child: Text('여성')),
                            ],
                            onChanged: (v) => setState(() => _memberMF = v ?? 'M'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _birthType,
                            decoration: const InputDecoration(labelText: '양력/음력'),
                            items: const [
                              DropdownMenuItem(value: 'S', child: Text('양력')),
                              DropdownMenuItem(value: 'L', child: Text('음력')),
                            ],
                            onChanged: (v) => setState(() => _birthType = v ?? 'S'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _birthCtrl,
                      decoration: const InputDecoration(
                        labelText: '생년월일',
                        hintText: 'YYYY-MM-DD',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _companyCtrl,
                      decoration: const InputDecoration(labelText: '직장 / 상호명'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _jobCtrl,
                      decoration: const InputDecoration(labelText: '직위 / 직책'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _addressCtrl,
                      decoration: const InputDecoration(labelText: '주소'),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryInk,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isSaving
                            ? const CircularProgressIndicator(color: AppColors.yolkGold)
                            : const Text(
                                '변경 내용 저장',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      '직장 / 주소 변경 이력',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryInk,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_histories.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Center(child: Text('기록된 변경 이력이 없습니다.')),
                        ),
                      )
                    else
                      ..._histories.map((h) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.badgeBg,
                                child: Icon(
                                  h.isWorkChange ? Icons.work_outline : Icons.home_outlined,
                                  color: AppColors.primaryInk,
                                ),
                              ),
                              title: Text(
                                h.isWorkChange ? '직장 정보 변경' : '주소 정보 변경',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                h.isWorkChange
                                    ? '${h.prevCompanyName} (${h.prevJobTitle}) → ${h.newCompanyName} (${h.newJobTitle})'
                                    : '${h.prevAddress} → ${h.newAddress}',
                              ),
                              trailing: Text(
                                h.changeDate,
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ),
                          )),
                  ],
                ),
              ),
            ),
    );
  }
}
