import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final SupabaseService _service = SupabaseService();

  bool _isLoading = true;
  bool _isEditing = false;
  bool _isChangingPassword = false;
  String? _errorMessage;
  String? _successMessage;

  Map<String, dynamic>? _userProfile;
  Map<String, dynamic>? _userWallet;
  User? _authUser;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      _authUser = _service.getCurrentUser();
      if (_authUser == null) {
        setState(() {
          _errorMessage = 'User not logged in';
          _isLoading = false;
        });
        return;
      }
      _userProfile = await _service.getProfile(_authUser!.id);
      _userWallet = await _service.getWallet(_authUser!.id);

      if (_userProfile != null) {
        _nameController.text = _userProfile!['name'] ?? '';
        _phoneController.text = _userProfile!['phone'] ?? '';
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading profile';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _updateProfile() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    if (name.isEmpty || phone.isEmpty) {
      setState(() => _errorMessage = 'အမည်နှင့် ဖုန်းနံပါတ် ဖြည့်ပါ');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });
    try {
      await _service.updateProfile(_authUser!.id, name, phone);
      setState(() {
        _successMessage = 'အောင်မြင်စွာ သိမ်းဆည်းပြီးပါပြီ';
        _isEditing = false;
      });
      await _loadUserData();
    } catch (e) {
      setState(() => _errorMessage = 'ပြင်ဆင်မှု မအောင်မြင်ပါ');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _changePassword() async {
    final currentPw = _currentPasswordController.text;
    final newPw = _newPasswordController.text;
    final confirmPw = _confirmPasswordController.text;

    if (currentPw.isEmpty || newPw.isEmpty || confirmPw.isEmpty) {
      setState(() => _errorMessage = 'စကားဝှက်အားလုံး ဖြည့်ပါ');
      return;
    }
    if (newPw != confirmPw) {
      setState(() => _errorMessage = 'စကားဝှက်အသစ် နှစ်ခုတူညီရပါမည်');
      return;
    }
    if (newPw.length < 6) {
      setState(() => _errorMessage = 'စကားဝှက်သည် အနည်းဆုံး ၆ လုံးရှိရပါမည်');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });
    try {
      await _service.signIn(email: _authUser!.email!, password: currentPw);
      await _service.updatePassword(newPw);
      setState(() {
        _successMessage = 'စကားဝှက် ပြောင်းလဲပြီးပါပြီ';
        _isChangingPassword = false;
      });
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
    } catch (e) {
      setState(() => _errorMessage = 'လက်ရှိစကားဝှက် မှားနေပါသည်');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A12),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF161625),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'ကိုယ်ရေးအချက်အလက်',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
        ),
        actions: [
          if (!_isEditing && !_isChangingPassword && !_isLoading)
            IconButton(
              icon: const Icon(Icons.edit_note_rounded, size: 26, color: Color(0xFF00E676)),
              onPressed: () => setState(() => _isEditing = true),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
          : RefreshIndicator(
              onRefresh: _loadUserData,
              color: const Color(0xFF00E676),
              backgroundColor: const Color(0xFF161625),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    _buildTopProfileCard(),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          _buildWalletCard(),
                          const SizedBox(height: 20),
                          if (_errorMessage != null) _buildAlert(true),
                          if (_successMessage != null) _buildAlert(false),
                          if (_isEditing) _buildEditForm(),
                          if (_isChangingPassword) _buildPasswordForm(),
                          if (!_isEditing && !_isChangingPassword)
                            _buildMenuOptions(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTopProfileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      decoration: const BoxDecoration(
        color: Color(0xFF161625),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 15,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF00E676), width: 2.5),
            ),
            child: CircleAvatar(
              radius: 40,
              backgroundColor: const Color(0xFF1B2238),
              child: Text(
                _userProfile?['name']?[0].toUpperCase() ?? 'U',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00E676),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _userProfile?['name'] ?? 'Unknown',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _authUser?.email ?? '',
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
          if (_userProfile?['role'] != null)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF00E676).withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF00E676).withOpacity(0.3)),
              ),
              child: Text(
                _userProfile!['role'].toString().toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF00E676),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWalletCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF161625),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF00E676).withOpacity(0.2)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            "ပိုက်ဆံအိတ် လက်ကျန်",
            style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            "${_userWallet?['balance'] ?? 0} MMK",
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: Color(0xFF00E676),
            ),
          ),
          const Divider(height: 30, color: Colors.white10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _walletStat(
                "သွင်းငွေ",
                "${_userWallet?['total_deposit'] ?? 0}",
                Icons.add_circle_outline,
                const Color(0xFF00E676),
              ),
              _walletStat(
                "သုံးစွဲမှု",
                "${_userWallet?['total_played'] ?? 0}",
                Icons.history_rounded,
                Colors.orangeAccent,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _walletStat(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
        ),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ],
    );
  }

  Widget _buildMenuOptions() {
    return Column(
      children: [
        _menuTile("စကားဝှက် ပြောင်းလဲရန်", Icons.lock_outline, () {
          setState(() {
            _isChangingPassword = true;
            _errorMessage = null;
            _successMessage = null;
          });
        }),
        _menuTile("Logout", Icons.logout_rounded, () async {
          await _service.signOut();
          if (mounted) Navigator.pushReplacementNamed(context, '/login');
        }, isDestructive: true),
      ],
    );
  }

  Widget _menuTile(
    String title,
    IconData icon,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF161625),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: isDestructive ? Colors.redAccent : const Color(0xFF00E676),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isDestructive ? Colors.redAccent : Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.white38),
        onTap: onTap,
      ),
    );
  }

  Widget _buildEditForm() {
    return _buildFormCard("အချက်အလက် ပြင်ဆင်ရန်", [
      _buildTextField(_nameController, "အမည်", Icons.person_outline),
      _buildTextField(
        _phoneController,
        "ဖုန်းနံပါတ်",
        Icons.phone_android_rounded,
      ),
      const SizedBox(height: 10),
      _formButtons(_updateProfile, () => setState(() => _isEditing = false)),
    ]);
  }

  Widget _buildPasswordForm() {
    return _buildFormCard("စကားဝှက် ပြောင်းလဲရန်", [
      _buildTextField(
        _currentPasswordController,
        "လက်ရှိ စကားဝှက်",
        Icons.lock_open_rounded,
        obscure: true,
      ),
      _buildTextField(
        _newPasswordController,
        "စကားဝှက်အသစ်",
        Icons.lock_outline,
        obscure: true,
      ),
      _buildTextField(
        _confirmPasswordController,
        "ထပ်မံ အတည်ပြုပါ",
        Icons.lock_outline,
        obscure: true,
      ),
      const SizedBox(height: 10),
      _formButtons(
        _changePassword,
        () => setState(() => _isChangingPassword = false),
      ),
    ]);
  }

  Widget _buildFormCard(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF161625),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController ctrl,
    String hint,
    IconData icon, {
    bool obscure = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: const Color(0xFF00E676)),
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38),
          filled: true,
          fillColor: const Color(0xFF0A0A12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _formButtons(VoidCallback onSave, VoidCallback onCancel) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: onSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E676),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: const Text(
              "သိမ်းမည်",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextButton(
            onPressed: onCancel,
            child: const Text(
              "မလုပ်တော့ပါ",
              style: TextStyle(color: Colors.white54),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAlert(bool isError) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: isError ? Colors.red.withOpacity(0.15) : Colors.green.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isError ? Colors.redAccent.withOpacity(0.3) : Colors.greenAccent.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: isError ? Colors.redAccent : Colors.greenAccent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isError ? _errorMessage! : _successMessage!,
              style: TextStyle(
                color: isError ? Colors.redAccent : Colors.greenAccent,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}