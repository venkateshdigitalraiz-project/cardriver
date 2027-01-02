import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'core/network/api_logger.dart';
import 'core/services/firebase_messaging_service.dart';
import 'core/services/socket_service.dart';
import 'core/storage/local_storage_service.dart';
import 'features/auth/data/datasources/auth_local_data_source.dart';
import 'features/auth/data/datasources/auth_remote_data_source.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/domain/usecases/get_intro_banners_usecase.dart';
import 'features/auth/domain/usecases/login_customer_usecase.dart';
import 'features/auth/domain/usecases/logout_usecase.dart';
import 'features/auth/domain/usecases/register_customer_usecase.dart';
import 'features/auth/domain/usecases/register_driver_usecase.dart';
import 'features/auth/domain/usecases/send_otp_usecase.dart';
import 'features/auth/domain/usecases/verify_otp_usecase.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/notifications/data/datasources/notification_remote_data_source.dart';
import 'features/notifications/data/repositories/notification_repository_impl.dart';
import 'features/notifications/domain/repositories/notification_repository.dart';
import 'features/notifications/domain/usecases/get_fcm_token_usecase.dart';
import 'features/notifications/domain/usecases/get_notifications_usecase.dart';
import 'features/notifications/domain/usecases/refresh_fcm_token_usecase.dart';
import 'features/notifications/domain/usecases/send_notification_usecase.dart';
import 'features/notifications/presentation/bloc/notification_bloc.dart';
import 'features/home/data/datasources/available_rides_remote_data_source.dart';
import 'features/home/data/datasources/home_remote_data_source.dart';
import 'features/home/data/repositories/home_repository_impl.dart';
import 'features/home/domain/repositories/home_repository.dart';
import 'features/home/domain/usecases/accept_ride_usecase.dart';
import 'features/home/domain/usecases/create_d_to_d_booking_usecase.dart';
import 'features/home/domain/usecases/get_available_rides_usecase.dart';
import 'features/home/domain/usecases/get_common_charges_usecase.dart';
import 'features/home/domain/usecases/cancel_expired_booking_usecase.dart';
import 'features/home/domain/usecases/reject_ride_usecase.dart';
import 'features/home/domain/usecases/update_duty_status_usecase.dart';
import 'features/home/presentation/bloc/home_bloc.dart';
import 'features/trip/data/datasources/trip_remote_data_source.dart';
import 'features/trip/data/repositories/trip_repository_impl.dart';
import 'features/trip/domain/repositories/trip_repository.dart';
import 'features/trip/domain/usecases/get_driver_booking_details_usecase.dart';
import 'features/trip/domain/usecases/get_driver_bookings_usecase.dart';
import 'features/trip/domain/usecases/confirm_booking_payment_usecase.dart';
import 'features/trip/domain/usecases/update_trip_status_usecase.dart';
import 'features/trip/presentation/bloc/trip_bloc.dart';
import 'features/trip/presentation/bloc/trip_details_bloc.dart';
import 'features/subscription/data/datasources/subscription_remote_data_source.dart';
import 'features/subscription/data/repositories/subscription_repository_impl.dart';
import 'features/subscription/domain/repositories/subscription_repository.dart';
import 'features/subscription/domain/usecases/activate_subscription_usecase.dart';
import 'features/subscription/domain/usecases/get_subscription_plans_usecase.dart';
import 'features/subscription/presentation/bloc/subscription_bloc.dart';
import 'features/subscription_history/data/datasources/subscription_history_remote_data_source.dart';
import 'features/subscription_history/data/repositories/subscription_history_repository_impl.dart';
import 'features/subscription_history/domain/repositories/subscription_history_repository.dart';
import 'features/subscription_history/domain/usecases/get_subscription_history_usecase.dart';
import 'features/subscription_history/presentation/bloc/subscription_history_bloc.dart';
import 'features/profile/data/datasources/profile_remote_datasource.dart';
import 'features/profile/data/repositories/profile_repository_impl.dart';
import 'features/profile/domain/repositories/profile_repository.dart';
import 'features/profile/domain/usecases/get_address_usecase.dart';
import 'features/profile/domain/usecases/get_driver_profile_usecase.dart';
import 'features/profile/domain/usecases/get_profile_menu_usecase.dart';
import 'features/profile/domain/usecases/open_whatsapp_helpline_usecase.dart';
import 'features/profile/domain/usecases/pick_image_usecase.dart';
import 'features/profile/domain/usecases/update_driver_profile_usecase.dart';
import 'features/profile/presentation/bloc/edit_profile_bloc.dart';
import 'features/profile/presentation/bloc/profile_bloc.dart';
import 'features/documents/data/datasources/documents_remote_datasource.dart';
import 'features/documents/data/repositories/documents_repository_impl.dart';
import 'features/documents/domain/repositories/documents_repository.dart';
import 'features/documents/domain/usecases/get_driver_documents_usecase.dart';
import 'features/documents/presentation/bloc/documents_bloc.dart';
import 'features/documents/presentation/bloc/documents_event.dart';
import 'features/profile/domain/entities/driver_documents_entity.dart';
import 'features/profile/domain/entities/driver_profile_entity.dart';
import 'features/wallet/data/datasources/driver_wallet_local_datasource.dart';
import 'features/wallet/data/repositories/driver_wallet_repository_impl.dart';
import 'features/wallet/domain/repositories/driver_wallet_repository.dart';
import 'features/wallet/domain/usecases/add_money_to_driver_wallet_usecase.dart';
import 'features/wallet/domain/usecases/get_driver_wallet_transactions_usecase.dart';
import 'features/wallet/domain/usecases/get_driver_wallet_usecase.dart';
import 'features/wallet/domain/usecases/withdraw_wallet_funds_usecase.dart';
import 'features/wallet/presentation/bloc/driver_wallet_bloc.dart';
import 'features/driver_jobs/data/datasources/driver_jobs_remote_datasource.dart';
import 'features/driver_jobs/data/repositories/driver_jobs_repository_impl.dart';
import 'features/driver_jobs/domain/entities/driver_job_entity.dart';
import 'features/driver_jobs/domain/usecases/accept_driver_job_usecase.dart';
import 'features/driver_jobs/domain/usecases/get_driver_jobs_usecase.dart';
import 'features/driver_jobs/domain/usecases/get_driver_job_details_usecase.dart';
import 'features/driver_jobs/domain/usecases/reject_driver_job_usecase.dart';
import 'features/driver_jobs/presentation/bloc/driver_jobs_bloc.dart';
import 'features/driver_jobs/presentation/bloc/driver_job_details_bloc.dart';
import 'features/rating/data/datasources/rating_remote_datasource.dart';
import 'features/rating/data/repositories/rating_repository_impl.dart';
import 'features/rating/domain/usecases/submit_rating_usecase.dart';
import 'features/rating/presentation/bloc/rating_bloc.dart';
import 'features/referral/data/datasources/referral_remote_datasource.dart';
import 'features/referral/data/repositories/referral_repository_impl.dart';
import 'features/referral/domain/usecases/get_referral_info_usecase.dart';
import 'features/referral/presentation/bloc/referral_bloc.dart';
import 'features/tickets/data/datasources/driver_tickets_remote_datasource.dart';
import 'features/tickets/data/repositories/driver_tickets_repository_impl.dart';
import 'features/tickets/domain/usecases/create_driver_ticket_usecase.dart';
import 'features/tickets/domain/usecases/get_driver_ticket_messages_usecase.dart';
import 'features/tickets/domain/usecases/get_driver_tickets_usecase.dart';
import 'features/tickets/domain/usecases/reply_driver_ticket_usecase.dart';
import 'features/tickets/presentation/bloc/driver_tickets_bloc.dart';

/// Service Locator / Dependency Injection Setup for Clean Architecture
class InjectionContainer {
  InjectionContainer._();

  // Core Services
  static late final FirebaseMessagingService firebaseMessagingService;
  static late final LocalStorageService localStorageService;
  static final SocketService socketService = SocketService();
  static final http.Client httpClient = LoggingHttpClient();
  static final Dio dioClient = createLoggedDio();

  // Documents Data Sources & Repositories
  static late final DocumentsRemoteDataSource documentsRemoteDataSource;
  static late final DocumentsRepository documentsRepository;

  // Documents UseCases
  static late final GetDriverDocumentsUseCase getDriverDocumentsUseCase;

  // Home Data Sources & Repositories
  static late final HomeRemoteDataSource homeRemoteDataSource;
  static late final HomeRepository homeRepository;

  // Home UseCases
  static late final GetAvailableRidesUseCase getAvailableRidesUseCase;
  static late final AcceptRideUseCase acceptRideUseCase;
  static late final RejectRideUseCase rejectRideUseCase;
  static late final CancelExpiredBookingUseCase cancelExpiredBookingUseCase;
  static late final CreateDtoDBookingUseCase createDtoDBookingUseCase;
  static late final GetCommonChargesUseCase getCommonChargesUseCase;
  static late final UpdateDutyStatusUseCase updateDutyStatusUseCase;

  // Trip Data Sources & Repositories
  static late final TripRemoteDataSource tripRemoteDataSource;
  static late final TripRepository tripRepository;

  // Trip UseCases
  static late final GetDriverBookingsUseCase getDriverBookingsUseCase;
  static late final GetDriverBookingDetailsUseCase
  getDriverBookingDetailsUseCase;
  static late final UpdateTripStatusUseCase updateTripStatusUseCase;
  static late final ConfirmBookingPaymentUseCase confirmBookingPaymentUseCase;

  // Subscription Data Sources & Repositories
  static late final SubscriptionRemoteDataSource subscriptionRemoteDataSource;
  static late final SubscriptionRepository subscriptionRepository;

  // Subscription UseCases
  static late final GetSubscriptionPlansUseCase getSubscriptionPlansUseCase;
  static late final ActivateSubscriptionUseCase activateSubscriptionUseCase;

  // Subscription History Data Sources & Repositories
  static late final SubscriptionHistoryRemoteDataSource
  subscriptionHistoryRemoteDataSource;
  static late final SubscriptionHistoryRepository subscriptionHistoryRepository;

  // Subscription History UseCases
  static late final GetSubscriptionHistoryUseCase getSubscriptionHistoryUseCase;

  // Auth Data Sources & Repositories
  static late final AuthRemoteDataSource authRemoteDataSource;
  static late final AuthLocalDataSource authLocalDataSource;
  static late final AuthRepository authRepository;

  // Auth UseCases
  static late final LoginCustomerUseCase loginCustomerUseCase;
  static late final SendOtpUseCase sendOtpUseCase;
  static late final VerifyOtpUseCase verifyOtpUseCase;
  static late final RegisterCustomerUseCase registerCustomerUseCase;
  static late final RegisterDriverUseCase registerDriverUseCase;
  static late final LogoutUseCase logoutUseCase;
  static late final GetIntroBannersUseCase getIntroBannersUseCase;

  // Notification Data Sources & Repositories
  static late final NotificationRemoteDataSource notificationRemoteDataSource;
  static late final NotificationRepository notificationRepository;

  // Notification UseCases
  static late final GetNotificationsUseCase getNotificationsUseCase;
  static late final SendNotificationUseCase sendNotificationUseCase;
  static late final GetFcmTokenUseCase getFcmTokenUseCase;
  static late final RefreshFcmTokenUseCase refreshFcmTokenUseCase;

  // Profile Data Sources & Repositories
  static late final ProfileRemoteDataSource profileRemoteDataSource;
  static late final ProfileRepository profileRepository;

  // Profile UseCases
  static late final GetDriverProfileUseCase getDriverProfileUseCase;
  static late final UpdateDriverProfileUseCase updateDriverProfileUseCase;
  static late final GetProfileMenuUseCase getProfileMenuUseCase;
  static late final OpenWhatsAppHelplineUseCase openWhatsAppHelplineUseCase;

  // Wallet Data Sources & Repositories
  static late final DriverWalletLocalDataSource driverWalletLocalDataSource;
  static late final DriverWalletRepository driverWalletRepository;

  // Wallet UseCases
  static late final GetDriverWalletUseCase getDriverWalletUseCase;
  static late final WithdrawWalletFundsUseCase withdrawWalletFundsUseCase;
  static late final AddMoneyToDriverWalletUseCase addMoneyToDriverWalletUseCase;
  static late final GetDriverWalletTransactionsUseCase
  getDriverWalletTransactionsUseCase;

  static void init() {
    // Core Services
    firebaseMessagingService = FirebaseMessagingService();
    localStorageService = LocalStorageService();
    // Pre-collect token from SharedPreferences into static data cache
    LocalStorageService.getOrCollectToken(localStorageService);
    // socketService is a singleton — no initialization needed here.

    // Data Sources
    authRemoteDataSource = AuthRemoteDataSourceImpl(dio: dioClient);
    authLocalDataSource = AuthLocalDataSourceImpl(
      storageService: localStorageService,
    );
    notificationRemoteDataSource = NotificationRemoteDataSourceImpl(
      messagingService: firebaseMessagingService,
    );

    // Repositories
    authRepository = AuthRepositoryImpl(
      remoteDataSource: authRemoteDataSource,
      localDataSource: authLocalDataSource,
      messagingService: firebaseMessagingService,
    );
    notificationRepository = NotificationRepositoryImpl(
      remoteDataSource: notificationRemoteDataSource,
    );

    // Auth UseCases
    loginCustomerUseCase = LoginCustomerUseCase(authRepository);
    sendOtpUseCase = SendOtpUseCase(authRepository);
    verifyOtpUseCase = VerifyOtpUseCase(authRepository);
    registerCustomerUseCase = RegisterCustomerUseCase(authRepository);
    registerDriverUseCase = RegisterDriverUseCase(authRepository);
    logoutUseCase = LogoutUseCase(authRepository);
    getIntroBannersUseCase = GetIntroBannersUseCase(authRepository);

    // Notification UseCases
    getNotificationsUseCase = GetNotificationsUseCase(notificationRepository);
    sendNotificationUseCase = SendNotificationUseCase(notificationRepository);
    getFcmTokenUseCase = GetFcmTokenUseCase(notificationRepository);
    refreshFcmTokenUseCase = RefreshFcmTokenUseCase(notificationRepository);

    // Home Data Sources & Repositories
    homeRemoteDataSource = HomeRemoteDataSourceImpl(dioClient: dioClient);
    homeRepository = HomeRepositoryImpl(remoteDataSource: homeRemoteDataSource);
    getAvailableRidesUseCase = GetAvailableRidesUseCase(homeRepository);
    acceptRideUseCase = AcceptRideUseCase(homeRepository);
    rejectRideUseCase = RejectRideUseCase(homeRepository);
    cancelExpiredBookingUseCase = CancelExpiredBookingUseCase(homeRepository);
    createDtoDBookingUseCase = CreateDtoDBookingUseCase(homeRepository);
    getCommonChargesUseCase = GetCommonChargesUseCase(homeRepository);
    updateDutyStatusUseCase = UpdateDutyStatusUseCase(homeRepository);

    // Trip Data Sources & Repositories
    tripRemoteDataSource = TripRemoteDataSourceImpl(client: httpClient);
    tripRepository = TripRepositoryImpl(remoteDataSource: tripRemoteDataSource);
    getDriverBookingsUseCase = GetDriverBookingsUseCase(tripRepository);
    getDriverBookingDetailsUseCase = GetDriverBookingDetailsUseCase(
      tripRepository,
    );
    updateTripStatusUseCase = UpdateTripStatusUseCase(tripRepository);
    confirmBookingPaymentUseCase = ConfirmBookingPaymentUseCase(tripRepository);

    // Subscription Data Sources & Repositories
    subscriptionRemoteDataSource = SubscriptionRemoteDataSourceImpl(
      client: httpClient,
    );
    subscriptionRepository = SubscriptionRepositoryImpl(
      remoteDataSource: subscriptionRemoteDataSource,
    );
    getSubscriptionPlansUseCase = GetSubscriptionPlansUseCase(
      subscriptionRepository,
    );
    activateSubscriptionUseCase = ActivateSubscriptionUseCase(
      subscriptionRepository,
    );

    // Subscription History Data Sources & Repositories
    subscriptionHistoryRemoteDataSource =
        SubscriptionHistoryRemoteDataSourceImpl(client: httpClient);
    subscriptionHistoryRepository = SubscriptionHistoryRepositoryImpl(
      remoteDataSource: subscriptionHistoryRemoteDataSource,
    );
    getSubscriptionHistoryUseCase = GetSubscriptionHistoryUseCase(
      subscriptionHistoryRepository,
    );

    // Profile Data Sources & Repositories
    profileRemoteDataSource = ProfileRemoteDataSourceImpl(
      client: httpClient,
      storageService: localStorageService,
    );
    profileRepository = ProfileRepositoryImpl(
      remoteDataSource: profileRemoteDataSource,
    );
    getDriverProfileUseCase = GetDriverProfileUseCase(profileRepository);
    updateDriverProfileUseCase = UpdateDriverProfileUseCase(profileRepository);
    getProfileMenuUseCase = GetProfileMenuUseCase();
    openWhatsAppHelplineUseCase = OpenWhatsAppHelplineUseCase();

    // Documents Data Sources & Repositories
    documentsRemoteDataSource = DocumentsRemoteDataSourceImpl(
      profileRemoteDataSource: profileRemoteDataSource,
    );
    documentsRepository = DocumentsRepositoryImpl(
      remoteDataSource: documentsRemoteDataSource,
    );
    getDriverDocumentsUseCase = GetDriverDocumentsUseCase(documentsRepository);

    // Wallet Data Sources & Repositories
    driverWalletLocalDataSource = DriverWalletLocalDataSourceImpl();
    driverWalletRepository = DriverWalletRepositoryImpl(
      localDataSource: driverWalletLocalDataSource,
    );
    getDriverWalletUseCase = GetDriverWalletUseCase(driverWalletRepository);
    withdrawWalletFundsUseCase = WithdrawWalletFundsUseCase(
      driverWalletRepository,
    );
    addMoneyToDriverWalletUseCase = AddMoneyToDriverWalletUseCase(
      driverWalletRepository,
    );
    getDriverWalletTransactionsUseCase = GetDriverWalletTransactionsUseCase(
      driverWalletRepository,
    );
  }

  static DocumentsBloc createDocumentsBloc({
    DriverDocumentsEntity? documents,
    DriverProfileEntity? profile,
    String? token,
  }) {
    final bloc = DocumentsBloc(
      getDriverDocumentsUseCase: getDriverDocumentsUseCase,
    );
    bloc.add(
      LoadDocumentsEvent(documents: documents, profile: profile, token: token),
    );
    return bloc;
  }

  static ProfileBloc createProfileBloc({String? driverToken}) {
    return ProfileBloc(
      getDriverProfileUseCase: getDriverProfileUseCase,
      getProfileMenuUseCase: getProfileMenuUseCase,
      openWhatsAppHelplineUseCase: openWhatsAppHelplineUseCase,
      driverToken: driverToken,
    );
  }

  static EditProfileBloc createEditProfileBloc() {
    return EditProfileBloc(
      pickImageUseCase: PickImageUseCase(),
      getAddressUseCase: GetAddressUseCase(),
      getDriverProfileUseCase: getDriverProfileUseCase,
      updateDriverProfileUseCase: updateDriverProfileUseCase,
    );
  }

  static AuthBloc createAuthBloc() {
    return AuthBloc(
      loginCustomerUseCase: loginCustomerUseCase,
      sendOtpUseCase: sendOtpUseCase,
      verifyOtpUseCase: verifyOtpUseCase,
      registerCustomerUseCase: registerCustomerUseCase,
      registerDriverUseCase: registerDriverUseCase,
      logoutUseCase: logoutUseCase,
      getIntroBannersUseCase: getIntroBannersUseCase,
      authRepository: authRepository,
    );
  }

  static NotificationBloc createNotificationBloc() {
    return NotificationBloc(
      getNotificationsUseCase: getNotificationsUseCase,
      sendNotificationUseCase: sendNotificationUseCase,
      getFcmTokenUseCase: getFcmTokenUseCase,
      refreshFcmTokenUseCase: refreshFcmTokenUseCase,
      repository: notificationRepository,
    );
  }

  static HomeBloc createHomeBloc({required String driverToken}) {
    return HomeBloc(
      remoteDataSource: AvailableRidesRemoteDataSourceImpl(),
      socketService: socketService,
      driverToken: driverToken,
      acceptRideUseCase: acceptRideUseCase,
      rejectRideUseCase: rejectRideUseCase,
      cancelExpiredBookingUseCase: cancelExpiredBookingUseCase,
      createDtoDBookingUseCase: createDtoDBookingUseCase,
      getCommonChargesUseCase: getCommonChargesUseCase,
      updateDutyStatusUseCase: updateDutyStatusUseCase,
      getSubscriptionPlansUseCase: getSubscriptionPlansUseCase,
      getDriverProfileUseCase: getDriverProfileUseCase,
    );
  }

  static TripBloc createTripBloc({String? driverToken}) {
    return TripBloc(
      getDriverBookingsUseCase: getDriverBookingsUseCase,
      updateTripStatusUseCase: updateTripStatusUseCase,
      confirmBookingPaymentUseCase: confirmBookingPaymentUseCase,
      tripRepository: tripRepository,
      remoteDataSource: tripRemoteDataSource,
      socketService: socketService,
      driverToken: driverToken,
    );
  }

  static TripDetailsBloc createTripDetailsBloc({String? driverToken}) {
    return TripDetailsBloc(
      getDriverBookingDetailsUseCase: getDriverBookingDetailsUseCase,
      tripRepository: tripRepository,
      remoteDataSource: tripRemoteDataSource,
      socketService: socketService,
      driverToken: driverToken,
    );
  }

  static SubscriptionBloc createSubscriptionBloc({
    String? driverToken,
    bool initialHasSubscription = false,
  }) {
    return SubscriptionBloc(
      getSubscriptionPlansUseCase: getSubscriptionPlansUseCase,
      activateSubscriptionUseCase: activateSubscriptionUseCase,
      getDriverProfileUseCase: getDriverProfileUseCase,
      driverToken: driverToken,
      initialHasSubscription: initialHasSubscription,
    );
  }

  static SubscriptionHistoryBloc createSubscriptionHistoryBloc({
    String? driverToken,
  }) {
    return SubscriptionHistoryBloc(
      getSubscriptionHistoryUseCase: getSubscriptionHistoryUseCase,
      driverToken: driverToken,
    );
  }

  static DriverWalletBloc createDriverWalletBloc() {
    return DriverWalletBloc(
      getDriverWalletUseCase: getDriverWalletUseCase,
      withdrawWalletFundsUseCase: withdrawWalletFundsUseCase,
      addMoneyToDriverWalletUseCase: addMoneyToDriverWalletUseCase,
    );
  }

  static DriverJobsBloc createDriverJobsBloc({String? driverToken}) {
    final remoteDataSource = DriverJobsRemoteDataSourceImpl(
      client: httpClient,
      storageService: localStorageService,
    );
    final repository = DriverJobsRepositoryImpl(
      remoteDataSource: remoteDataSource,
    );
    final getJobsUseCase = GetDriverJobsUseCase(repository);
    final getJobDetailsUseCase = GetDriverJobDetailsUseCase(repository);
    final acceptJobUseCase = AcceptDriverJobUseCase(repository);
    final rejectJobUseCase = RejectDriverJobUseCase(repository);

    return DriverJobsBloc(
      getDriverJobsUseCase: getJobsUseCase,
      getDriverJobDetailsUseCase: getJobDetailsUseCase,
      acceptDriverJobUseCase: acceptJobUseCase,
      rejectDriverJobUseCase: rejectJobUseCase,
      driverToken: driverToken,
    );
  }

  static DriverJobDetailsBloc createDriverJobDetailsBloc({
    required String jobId,
    String? driverToken,
    DriverJobEntity? initialJob,
  }) {
    final remoteDataSource = DriverJobsRemoteDataSourceImpl(
      client: httpClient,
      storageService: localStorageService,
    );
    final repository = DriverJobsRepositoryImpl(
      remoteDataSource: remoteDataSource,
    );
    final useCase = GetDriverJobDetailsUseCase(repository);

    return DriverJobDetailsBloc(
      getDriverJobDetailsUseCase: useCase,
      driverToken: driverToken,
      initialJob: initialJob,
    );
  }

  static RatingBloc createRatingBloc() {
    final remoteDataSource = RatingRemoteDataSourceImpl(client: httpClient);
    final repository = RatingRepositoryImpl(remoteDataSource: remoteDataSource);
    final submitRatingUseCase = SubmitRatingUseCase(repository);

    return RatingBloc(submitRatingUseCase: submitRatingUseCase);
  }

  static ReferralBloc createReferralBloc() {
    final remoteDataSource = ReferralRemoteDataSourceImpl(client: httpClient);
    final repository = ReferralRepositoryImpl(
      remoteDataSource: remoteDataSource,
    );
    final getReferralInfoUseCase = GetReferralInfoUseCase(repository);

    return ReferralBloc(getReferralInfoUseCase: getReferralInfoUseCase);
  }

  static DriverTicketsBloc createDriverTicketsBloc({String? driverToken}) {
    final remoteDataSource = DriverTicketsRemoteDataSourceImpl(
      client: httpClient,
    );
    final repository = DriverTicketsRepositoryImpl(
      remoteDataSource: remoteDataSource,
    );
    return DriverTicketsBloc(
      getDriverTicketsUseCase: GetDriverTicketsUseCase(repository),
      createDriverTicketUseCase: CreateDriverTicketUseCase(repository),
      getDriverTicketMessagesUseCase: GetDriverTicketMessagesUseCase(repository),
      replyDriverTicketUseCase: ReplyDriverTicketUseCase(repository),
      driverToken: driverToken,
    );
  }
}
