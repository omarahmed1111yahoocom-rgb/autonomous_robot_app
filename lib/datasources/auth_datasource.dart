import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';
// import '../models/admin_model.dart';
// import '../models/customer_model.dart';

class AuthDatasource {
  final SupabaseClient _client = Supabase.instance.client;

  // ── Create a customer account ──────────────────────────────────────────────
  Future<UserModel> signUpCustomer({
    required String name,
    required String email,
    required String password,
  }) async {
    // 1. Create auth user in Supabase Auth
    final authResponse = await _client.auth.signUp(
      email: email,
      password: password,
    );

    final user = authResponse.user ?? authResponse.session?.user;
    if (user == null) {
      throw Exception('Signup failed: no user returned from Supabase auth');
    }

    final userId = user.id;

    // If signUp did not produce a session (email confirm flows), sign in
    // immediately so the client becomes authenticated for subsequent
    // inserts that may require an authenticated role.
    if (authResponse.session == null) {
      try {
        final signInResponse = await _client.auth.signInWithPassword(
          email: email,
          password: password,
        );

        if (signInResponse.session == null || signInResponse.user == null) {
          throw Exception(
            'Account created, but sign in failed. Confirm the email or log in before continuing.',
          );
        }
      } catch (error) {
        throw Exception(
          'Account created, but sign in failed. Confirm the email or log in before continuing. ${error.toString()}',
        );
      }
    }

    // 2. Insert into users table
    final userRow = await _client
        .from('users')
        .insert({
          'id': userId,
          'name': name,
          'email': email,
          'password_hash': 'managed_by_supabase_auth',
          'role': 'customer',
        })
        .select()
        .maybeSingle();

    if (userRow == null) {
      throw Exception('Signup failed: users row not returned from database');
    }

    // 3. Insert into customers table
    await _client.from('customers').insert({
      'user_id': userId,
      'loyalty_points': 0,
    });

    return UserModel.fromJson(userRow);
  }

  // ── Create a kitchen staff account ─────────────────────────────────────────
Future<UserModel> signUpKitchenStaff({
  required String name,
  required String email,
  required String password,
  required String restaurantId,
  String? station,
}) async {
  // Save admin's current session before it gets replaced
  final adminSession = _client.auth.currentSession;
  if (adminSession == null) throw Exception('Admin is not logged in.');

  try {
    // 1. Create auth user — this replaces the active session with the new user
    final authResponse = await _client.auth.signUp(
      email: email,
      password: password,
    );

    final user = authResponse.user ?? authResponse.session?.user;
    if (user == null) {
      throw Exception('Signup failed: no user returned from Supabase auth');
    }

    final userId = user.id;

    // Ensure we have a session to make inserts (sign in as new user if needed)
    if (authResponse.session == null) {
      await _client.auth.signInWithPassword(email: email, password: password);
    }

    // 2. Insert into public.users
    final userRow = await _client
        .from('users')
        .insert({
          'id': userId,
          'name': name,
          'email': email,
          'password_hash': password,
          'role': 'kitchen_staff',
        })
        .select()
        .maybeSingle();

    if (userRow == null) {
      throw Exception('Signup failed: users row not returned from database');
    }

    // 3. Insert into public.kitchen_staff
    await _client.from('kitchen_staff').insert({
      'user_id': userId,
      'restaurant_id': restaurantId,
      if (station != null) 'station': station,
    });

    return UserModel.fromJson(userRow);
  } finally {
    // Always restore the admin's session, even if something above threw
    await _client.auth.setSession(adminSession.refreshToken!);
  }
}

  // ── Create an admin account ────────────────────────────────────────────────
  // Note: restaurantId is inserted AFTER the restaurant is created in step 2.
  // This just creates the user and returns the userId so the flow can continue.
  Future<String> signUpAdmin({
    required String name,
    required String email,
    required String password,
  }) async {
    // 1. Create auth user
    final authResponse = await _client.auth.signUp(
      email: email,
      password: password,
    );
    final user = authResponse.user ?? authResponse.session?.user;
    if (user == null) {
      throw Exception('Signup failed: no user returned from Supabase auth');
    }

    final userId = user.id;

    // Ensure the client has an authenticated session. In some Supabase
    // configurations signUp does not create a session (email confirm flows),
    // which prevents subsequent inserts that require an authenticated role.
    // Attempt to sign in immediately with the provided credentials so the
    // client becomes authenticated for the next step (creating the restaurant).
    // If sign-in fails, surface a clear error now instead of continuing.
    if (authResponse.session == null) {
      try {
        final signInResponse = await _client.auth.signInWithPassword(
          email: email,
          password: password,
        );

        if (signInResponse.session == null || signInResponse.user == null) {
          throw Exception(
            'Admin account created, but sign in failed. Confirm the admin email or log in before creating the restaurant.',
          );
        }
      } catch (error) {
        throw Exception(
          'Admin account created, but sign in failed. Confirm the admin email or log in before creating the restaurant. ${error.toString()}',
        );
      }
    }

    // 2. Insert into users table
    await _client.from('users').insert({
      'id': userId,
      'name': name,
      'email': email,
      'password_hash': 'managed_by_supabase_auth',
      'role': 'admin',
    });

    // admins table is inserted later once restaurant is created
    return userId;
  }

  // ── Link admin to restaurant (called after restaurant is created) ──────────
  Future<void> linkAdminToRestaurant({
    required String userId,
    required String restaurantId,
  }) async {
    await _client.from('admins').insert({
      'user_id': userId,
      'restaurant_id': restaurantId,
    });
  }

  // ── Login ──────────────────────────────────────────────────────────────────
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final authResponse = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    if (authResponse.user == null) {
      throw Exception('Login failed');
    }

    final userId = authResponse.user!.id;

    final userRow = await _client
        .from('users')
        .select()
        .eq('id', userId)
        .single();

    return UserModel.fromJson(userRow);
  }

  // ── Fetch current logged-in user's role/profile ────────────────────────────
  Future<UserModel> getCurrentUserProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('No authenticated user found.');
    }

    final userRow = await _client
        .from('users')
        .select()
        .eq('id', user.id)
        .single();

    return UserModel.fromJson(userRow);
  }

  // ── Logout ─────────────────────────────────────────────────────────────────
  Future<void> logout() async {
    await _client.auth.signOut();
  }
}
