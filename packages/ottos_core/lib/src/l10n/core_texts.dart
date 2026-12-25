import '../models/cash.dart';
import '../models/remittance.dart';

/// User-facing texts of the shared package. The interface is in Spanish only.
abstract final class CoreTexts {
  // Errors
  static const networkError = 'No se pudo conectar con el servidor. Revisa tu conexión.';
  static const invalidCredentials = 'Correo o contraseña incorrectos.';
  static const sessionExpired = 'Tu sesión expiró. Vuelve a iniciar sesión.';
  static const forbidden = 'No tienes permiso para realizar esta acción.';
  static const notFound = 'No se encontró lo que buscabas.';
  static const invalidRequest = 'Los datos enviados no son válidos.';
  static const unexpectedError = 'Ocurrió un error inesperado. Inténtalo de nuevo.';
  static const noAccessToApp = 'Tu usuario no tiene acceso a esta aplicación.';
  static String tooManyLoginAttempts(int minutes) =>
      'Demasiados intentos. Prueba de nuevo en ${minutes == 1 ? '1 minuto' : '$minutes minutos'}.';

  static String amountBelowMinimum(String minimum) => 'El monto mínimo es $minimum.';
  static const conflict = 'La operación no se pudo completar en el estado actual. Recarga e inténtalo de nuevo.';

  /// Messages for the backend's error codes (README, "Errors"). Codes are never
  /// renamed; a code missing here falls back to a message by HTTP status.
  static const errorCodes = {
    'INVALID_CREDENTIALS': invalidCredentials,
    'VALIDATION_FAILED': invalidRequest,
    'CONCURRENT_UPDATE': 'Otra persona modificó estos datos a la vez. Inténtalo de nuevo.',
    'AMOUNT_TOO_SMALL': 'El monto es demasiado pequeño: no alcanza para entregar nada.',
    'INVALID_AMOUNT': 'El monto no es válido.',
    'BENEFICIARY_UNAVAILABLE': 'El beneficiario no existe o está inactivo.',
    'CUSTOMER_UNAVAILABLE': 'El remitente no existe o está inactivo.',
    'NO_ACTIVE_CORRIDOR': 'No se envía dinero en esa moneda.',
    'NO_EXCHANGE_RATE': 'No hay tasa de cambio configurada para esa moneda.',
    'NO_FEE_RULE': 'No hay comisión configurada para esa moneda.',
    'COURIER_REQUIRED': 'Elige un repartidor.',
    'INVALID_COURIER': 'Ese usuario no es un repartidor.',
    'COURIER_NOT_ASSIGNED': 'La remesa no está asignada a ti.',
    'INCORRECT_PIN': 'El PIN no es correcto.',
    'INVALID_OCCURRED_AT': 'La hora de la acción no es válida: es futura, demasiado antigua o anterior a la remesa.',
    'ACTION_ID_CONFLICT': 'Esta acción ya se registró con otros datos.',
    'REVIEW_NOT_PENDING': 'Ya no está pendiente de revisión.',
    'INVALID_CURRENCY': 'Una de las dos monedas tiene que ser USD, y tienen que ser distintas.',
    'INVALID_RATE': 'Escribe una tasa mayor que 0.',
    'EXCHANGE_NOT_FOUND': 'No se encontró ese cambio de moneda.',
    'INVALID_POSTPONE_DATE': 'La nueva fecha debe ser posterior a la fecha prevista.',
    'REMITTANCE_NOT_FOUND': 'No se encontró la remesa.',
    'REMITTANCE_ALREADY_COMPLETED': 'La remesa ya está completada.',
    'REMITTANCE_VOIDED': 'La remesa está anulada: ya no se puede cambiar.',
    'REMITTANCE_ALREADY_VOIDED': 'La remesa ya estaba anulada.',
    'REMITTANCE_NOT_ASSIGNABLE': 'La remesa no se puede asignar en su estado actual.',
    'REMITTANCE_NOT_COMPLETABLE': 'La remesa no se puede completar en su estado actual.',
    'TRANSITION_NOT_ALLOWED': 'Ese cambio de estado no está permitido.',
    'TRANSITION_FORBIDDEN': forbidden,
    'CUSTOMER_NOT_FOUND': 'No se encontró el remitente.',
    'BENEFICIARY_NOT_FOUND': 'No se encontró el beneficiario.',
    'RATE_NOT_ALLOWED': 'Solo las recogidas pueden llevar su propia tasa.',
    'APP_UPDATE_REQUIRED': 'Esta versión de la app ya no funciona. Actualízala para continuar.',
    'FEE_NOT_ALLOWED': 'Solo las recogidas pueden llevar su propia comisión.',
    'ON_THE_HOUSE_NOT_ALLOWED':
        'No tienes permiso para registrar remesas por la casa. Si te lo acaban de dar, sal y vuelve a entrar.',
    'ON_THE_HOUSE_DELIVERY_ONLY': 'Solo las entregas pueden ir por la casa.',
    'ON_THE_HOUSE_REASON_REQUIRED': 'Escribe el motivo de por la casa.',
    'CUSTOMER_ALREADY_REGISTERED': 'Ya hay un cliente con ese nombre, teléfono y dirección.',
    'BENEFICIARY_INACTIVE': 'Coincide con un beneficiario borrado; restáuralo en el panel.',
    'INVALID_PHONE': 'El teléfono no es válido.',
    'UNKNOWN_MUNICIPALITY': 'El municipio no existe.',
    'INCORRECT_CURRENT_PASSWORD': 'La contraseña actual no es correcta.',
    'INCIDENT_NOTE_REQUIRED': 'Explica qué pasó en la nota.',
    'NO_BUSINESS_CASH': 'La caja del negocio no maneja esa moneda.',
    'FIXED_RATE': 'La tasa de este corredor siempre es 1.',
    'FEE_PERCENTAGE_TOO_HIGH': 'Un porcentaje de comisión no puede pasar de 100.',
    'INVALID_FEE_RANGE': 'La comisión mínima no puede ser mayor que la máxima.',
    'CORRIDOR_NOT_FOUND': 'No se encontró el corredor.',
    'EMAIL_TAKEN': 'Ya hay un usuario con ese correo.',
    'CANNOT_DEACTIVATE_SELF': 'No puedes desactivar tu propia cuenta.',
    'LAST_ADMIN': 'Debe quedar al menos un administrador activo.',
    'INVALID_TIME_ZONE': 'La zona horaria no es válida. Usa un desfase fijo entre UTC−12 y UTC+14.',
    'CANNOT_RESET_OWN_PASSWORD': 'Tu contraseña se cambia desde «Cambiar contraseña», en el menú de tu cuenta.',
    'PERMISSION_ESCALATION': 'Esta acción necesita permisos que tú no tienes.',
    'UNKNOWN_ROLES': 'Alguno de los roles ya no existe. Recarga e inténtalo de nuevo.',
    'USER_NOT_FOUND': 'No se encontró el usuario.',
    'ROLE_NOT_FOUND': 'No se encontró el rol.',
    'ROLE_CODE_TAKEN': 'Ya hay un rol con ese código.',
    'ROLE_IN_USE': 'El rol está asignado a usuarios; quítaselo antes de eliminarlo.',
    'BUILT_IN_ROLE': 'Este rol viene con el sistema y no se puede cambiar.',
    'UNKNOWN_PERMISSIONS': 'Alguno de los permisos ya no existe. Recarga e inténtalo de nuevo.',
  };

  // Login
  static const loginTitle = 'Iniciar sesión';
  static const email = 'Correo electrónico';
  static const password = 'Contraseña';
  static const enter = 'Entrar';
  static const emailRequired = 'Escribe tu correo';
  static const emailInvalid = 'Correo no válido';
  static const passwordRequired = 'Escribe tu contraseña';
  static const requiredField = 'Obligatorio';

  // Customer and beneficiary forms (panel and app)
  static const documentNumber = 'Número de documento';
  static const documentType = 'Tipo de documento';
  static const phone = 'Teléfono';
  static const fullName = 'Nombre completo';
  static const newCustomer = 'Nuevo cliente';
  static const pickFromContacts = 'Elegir de contactos';
  static const editCustomer = 'Editar cliente';
  static const phoneInvalid = 'Teléfono no válido';
  static const save = 'Guardar';
  static const notes = 'Notas';
  static const address = 'Dirección';
  static const newBeneficiary = 'Nuevo beneficiario';
  static const editBeneficiary = 'Editar beneficiario';
  static const reference = 'Referencia';
  static const municipality = 'Municipio';
  static const province = 'Provincia';
  static const neighborhood = 'Reparto';
  static const betweenStreets = 'Entre calles';
  static const houseNumber = 'Número';
  static const street = 'Calle';
  static const alternatePhone = 'Teléfono alternativo';
  static const amount = 'Monto';

  // New remittance (panel and app); the *App ones are the app's wording
  static const customer = 'Remitente';
  static const beneficiary = 'Beneficiario';
  static const searchCustomer = 'Nombre o teléfono';
  static const searchCustomerApp = 'Busca por nombre o teléfono';
  static const changeCustomer = 'Cambiar remitente';
  static const newSender = 'Nuevo remitente';
  static const chooseCustomerFirst = 'Elige primero el remitente';
  static const noBeneficiaries = 'Este remitente no tiene beneficiarios todavía. Búscalo entre todos o crea uno.';
  static const quoteHint = 'Escribe el monto para ver la comisión y lo que se entrega.';
  static const pickupQuoteHint = 'Escribe el monto para ver la comisión.';
  static const fee = 'Comisión';
  static const rate = 'Tasa';
  static const cashToCollect = 'Se recoge';
  static const quoteTotal = 'Total cobrado';
  static const quoteTotalApp = 'Total a cobrar';
  static const quoteToDeliver = 'A entregar';
  static const quoteToDeliverApp = 'Se entrega';

  // Assigning
  static const courier = 'Repartidor';
  static const assignCourier = 'Asignar repartidor';
  static const reassignCourier = 'Reasignar repartidor';
  static const assign = 'Asignar';
  static const noCouriers = 'No hay repartidores disponibles.';
  static String openRemittances(int count) => count == 1 ? '1 remesa abierta' : '$count remesas abiertas';

  // Money pending (REQ-021).
  static const pendingToDeliver = 'Pendiente por entregar';
  static const pendingToCollect = 'Pendiente por recoger';
  static const nothingPending = 'Nada pendiente';
  static String remittanceCount(int count) => count == 1 ? '1 remesa' : '$count remesas';
  static const currency = 'Moneda';
  static const noteOptional = 'Nota (opcional)';
  static const amountRequired = 'Escribe un monto mayor que 0';
  static String movementRegistered(String amount) => 'Movimiento de $amount registrado';
  static const movementUnconfirmed =
      'No llegó la respuesta del servidor: el movimiento puede haberse registrado. Revisa los movimientos antes de '
      'repetirlo.';

  // Business cash (panel and app)
  static const businessCash = 'Caja del negocio';
  static const movements = 'Movimientos';
  static const movementType = 'Tipo';
  static const allMovementTypes = 'Todos los tipos';
  static const noMovements = 'Sin movimientos.';
  static const noMovementsFiltered = 'No hay movimientos con estos filtros';
  static const clearFilters = 'Quitar filtros';
  static const system = 'El sistema';
  static const deposit = 'Depositar';
  static const withdraw = 'Retirar';
  static const depositHelp = 'Dinero que entra a la caja desde fuera: capital, CUP comprados…';
  static const withdrawHelp = 'Dinero que sale de la caja: gastos, USD vendidos…';

  /// Movement names from the business's point of view.
  static String movementTitle(CashMovementType type) => switch (type) {
    // Only in old data: since 2026-10-13 registering a remittance moves no cash.
    CashMovementType.remittancePayment => 'Cobro de remesa',
    CashMovementType.courierFunding => 'Fondos a repartidor',
    CashMovementType.deliveryPayout => 'Entrega de remesa',
    CashMovementType.pickupCollection => 'Recogida de remesa',
    CashMovementType.courierReturn => 'Devolución de repartidor',
    CashMovementType.businessDeposit => 'Depósito',
    CashMovementType.businessWithdrawal => 'Retiro',
    CashMovementType.courierExchangeOut => 'Cambio de moneda: entregado',
    CashMovementType.courierExchangeIn => 'Cambio de moneda: recibido',
    CashMovementType.remittanceVoidReversal => 'Anulación de remesa',
    CashMovementType.unknown => 'Movimiento',
  };

  /// What a remittance's movement was, under its beneficiary's name.
  static String movementKind(CashMovementType type) => switch (type) {
    CashMovementType.remittancePayment => 'Cobro',
    CashMovementType.deliveryPayout => delivery,
    CashMovementType.pickupCollection => pickup,
    CashMovementType.remittanceVoidReversal => 'Anulación',
    _ => movementTitle(type),
  };

  // Pickup rate
  static const pickupRate = 'Tasa de esta recogida';
  static String pickupRateConfigured(String rate) => 'Configurada: $rate. Cámbiala si hoy es otra.';
  static const rateTypedByHand = 'indicada a mano';
  static const pickupFee = 'Comisión de esta recogida';
  static const pickupFeeHelp = 'Vacía: la comisión configurada. Puede ser 0.';
  static const rateInformative = 'solo informativa';

  // Currency exchange
  static const exchangeTitle = 'Cambiar moneda';
  static const exchangeAmount = 'Monto que cambias';
  static const exchangeRate = 'Tasa a la que cambiaste';
  static const exchangeConfirm = 'Registrar cambio';
  static const exchangeHint = 'Escribe el monto y la tasa para ver lo que recibes.';
  static const exchange = 'Cambio de moneda';
  static String exchangeResult(String from, String to) => 'Entregas $from y recibes $to';
  static String exchangeRateValue(String rate) => 'a $rate CUP por USD';
  static String registeredNotAssigned(String reason) => 'Remesa registrada, pero no se pudo asignar: $reason';
  static const showPassword = 'Mostrar contraseña';
  static const hidePassword = 'Ocultar contraseña';

  // Passwords
  static const changePassword = 'Cambiar contraseña';
  static const currentPassword = 'Contraseña actual';
  static const newPassword = 'Contraseña nueva';
  static const repeatPassword = 'Repite la contraseña nueva';
  static const passwordHint = 'Entre 8 y 72 caracteres';
  static const passwordTooShort = 'Al menos 8 caracteres';
  static const passwordTooLong = 'Como máximo 72 caracteres';
  static const passwordsDiffer = 'No coincide con la contraseña nueva';
  static const samePassword = 'Debe ser distinta de la actual';
  static const changePasswordHelp = 'Al cambiarla se cerrará tu sesión en todos los dispositivos.';
  static const passwordChanged = 'Contraseña cambiada. Entra con la contraseña nueva.';

  // Roles
  /// The roles the backend seeds, by code: (English name, English description, Spanish name, Spanish description).
  /// The backend keeps them in English; SALES and DELIVERY can be renamed, and a renamed one shows as typed.
  static const _systemRoles = {
    'ADMIN': ('Administrator', 'Full access to the system', 'Administrador', 'Acceso completo al sistema'),
    'SALES': ('Sales', 'Registers and charges remittances', 'Ventas', 'Registra y cobra las remesas'),
    'DELIVERY': (
      'Delivery',
      'Delivers remittances to beneficiaries',
      'Repartidor',
      'Entrega las remesas a los beneficiarios',
    ),
  };

  /// The role's name in Spanish while it keeps the backend's original English one.
  static String roleName(String code, String name) {
    final seed = _systemRoles[code];
    return seed != null && name == seed.$1 ? seed.$3 : name;
  }

  /// A system role's name in Spanish by its code (`SALES` → Ventas); others keep the code.
  static String roleCode(String code) => _systemRoles[code]?.$3 ?? code;

  /// The role's description in Spanish while it keeps the backend's original English one.
  static String? roleDescription(String code, String? description) {
    final seed = _systemRoles[code];
    return seed != null && description == seed.$2 ? seed.$4 : description;
  }

  // Remember me and fingerprint
  static const rememberEmail = 'Recordar mi usuario';
  // App updates
  static const updateRequiredTitle = 'Actualiza para continuar';
  static const updateRequiredBody = 'Esta versión de la app ya no funciona. Instala la nueva para seguir trabajando.';
  static const updateAvailable = 'Hay una versión nueva de la app';
  static String newVersion(String version) => 'Versión $version';
  static const update = 'Actualizar';
  static const later = 'Más tarde';
  static String downloadingUpdate(double? progress) =>
      progress == null ? 'Descargando…' : 'Descargando… ${(progress * 100).round()} %';
  static const updateDownloadFailed = 'No se pudo descargar la actualización';
  static const installPermission = 'Para actualizar, permite que Ottos instale apps';
  static const openSettings = 'Abrir ajustes';
  static const searchOtherBeneficiary = 'Buscar otro beneficiario';
  static const searchBeneficiaryHint = 'Nombre o teléfono del beneficiario';
  static const searchBeneficiaryHelp =
      'Busca entre todos los beneficiarios. Al registrar la remesa queda vinculado a este remitente.';
  static const noBeneficiariesFound = 'No hay beneficiarios con ese nombre o teléfono.';
  static const typeToSearch = 'Escribe al menos 2 letras o números.';
  static const biometricLogin = 'Entrar con huella';
  static const biometricOfferTitle = '¿Entrar con huella la próxima vez?';
  static const biometricOfferBody =
      'Tu acceso se guarda protegido en este teléfono y solo se usa después de comprobar tu huella o tu cara.';
  static const biometricYes = 'Usar huella';
  static const biometricNo = 'Ahora no';
  static const biometricEnableReason = 'Confirma tu huella para entrar con ella la próxima vez';
  static const biometricLoginReason = 'Entra en Ottos con tu huella';
  static const biometricOutdated = 'Tu contraseña cambió. Escríbela una vez para volver a entrar con huella.';
  static String biometricLoginAs(String email) => 'Entrar con huella como $email';
  static const biometricPromptSubtitle = 'Confirma tu huella para usar el acceso guardado en este teléfono';
  static const biometricReset =
      'La huella guardada ya no sirve en este teléfono. Entra con tu contraseña y vuelve a activarla.';
  static String forgetBiometricLogin(String email) => 'Olvidar la entrada con huella de $email';
  static const forgetBiometricLoginHelp = 'Márcalo si otra persona va a usar este teléfono.';
  static const logoutQuestion = '¿Cerrar sesión en este teléfono?';

  // Common
  static const retry = 'Reintentar';
  static const logout = 'Cerrar sesión';
  static const cancel = 'Cancelar';
  static const confirm = 'Confirmar';
  static const empty = 'No hay nada que mostrar.';

  // Dropdowns (REQ-027)
  static const noMatches = 'Sin resultados';

  /// «Buscar municipio», from the field's label («Municipio *»).
  static String searchIn(String label) => 'Buscar ${label.replaceAll('*', '').trim().toLowerCase()}';

  // Remittances
  static const late = 'Atrasada';
  static const postpone = 'Aplazar';

  // Delivered or collected by the business, without a courier (sales and admin)
  static const deliveredByBusiness = 'Entregada por el negocio';
  static const collectedByBusiness = 'Recogida por el negocio';
  static String byBusinessTitle(String label, {required bool isPickup}) =>
      isPickup ? 'Recogida por el negocio: $label' : 'Entregada por el negocio: $label';
  static String byBusinessHelp(String amount, {required bool isPickup, required bool hasCourier}) => [
    isPickup
        ? 'Queda recogida sin repartidor y los $amount entran en la caja del negocio.'
        : 'Queda entregada sin repartidor y los $amount salen de la caja del negocio, aunque se quede en negativo.',
    if (hasCourier) 'Se le quita al repartidor: desaparece de su lista y de su teléfono.',
    'No pide PIN.',
  ].join(' ');

  // Incidents
  static const reportIncident = 'No se pudo entregar';
  static const reportIncidentPickup = 'No se pudo recoger';
  static const incidentTitle = '¿Qué pasó?';
  static const incidentNote = 'Nota';
  static const incidentNoteOptional = 'Nota (opcional)';
  static const incidentNoteRequired = 'Explica qué pasó';
  static const report = 'Reportar';
  static const incidentReported = 'Incidencia reportada';
  static const incident = 'Incidencia';

  /// Name of a remittance status, by its code and the remittance [type]: the
  /// final status is "Entregada" for a delivery and "Recogida" for a pickup;
  /// without a type (filters, counts) it names both. Unknown codes show
  /// [fallback], the backend's name, or the code itself.
  static String statusName(String code, {RemittanceType? type, String? fallback}) => switch ((code, type)) {
    ('PAID', _) => 'Pagada',
    ('ASSIGNED', _) => 'Asignada',
    ('DELIVERED', RemittanceType.delivery) => 'Entregada',
    ('DELIVERED', RemittanceType.pickup) => 'Recogida',
    ('DELIVERED', null) => 'Entregada o recogida',
    _ => fallback == null || fallback.isEmpty ? code : fallback,
  };

  static const review = 'Revisar';
  static const toReview = 'Para revisar';

  static String reviewReason(ReviewReason reason) => switch (reason) {
    ReviewReason.deliveredAfterReassignment => 'Entregada después de reasignarla',
    ReviewReason.pinMismatch => 'Entregada sin conexión con un PIN que no coincide',
    ReviewReason.duplicateDelivery => 'Dos personas dicen haberla entregado',
    ReviewReason.lateSync => 'Sincronizada más de 7 días después',
    ReviewReason.unusualExchangeRate => 'Tasa de cambio lejos de la configurada',
    ReviewReason.other => 'Marcada para revisión',
  };

  static String incidentReason(IncidentReason reason) => switch (reason) {
    IncidentReason.notHome => 'No estaba en casa',
    IncidentReason.wrongAddress => 'Dirección errónea',
    IncidentReason.unreachable => 'No contesta el teléfono',
    IncidentReason.refused => 'No la acepta',
    IncidentReason.other => 'Otro motivo',
  };

  // Complete dialog
  static const confirmDelivery = 'Confirmar entrega';
  static const confirmCollection = 'Confirmar recogida';
  static const pin = 'PIN del beneficiario';
  static String pinLength(int digits) => 'El PIN tiene $digits dígitos.';
  static const pinHint = 'Opcional si el remitente no recibió PIN';
  static const note = 'Nota (opcional)';

  // Postpone dialog
  static const postponeTitle = 'Aplazar remesa';
  static const newDate = 'Nueva fecha';
  static const reason = 'Motivo';
  static const reasonRequired = 'Escribe el motivo';
  // Voided remittances
  static const voided = 'Anulada';
  static String voidedBy(String? name) => name == null || name.isEmpty ? 'Remesa anulada' : 'Anulada por $name';
  static const voidReason = 'Motivo';
  static const voidedHelp = 'No cuenta en reportes ni listas de trabajo, y ya no se puede cambiar.';

  // Voiding a remittance (panel and app)
  static const voidAction = 'Anular';
  static String voidTitle(String label) => 'Anular la remesa: $label';
  static const voidHelp =
      'La remesa queda guardada pero deja de contar en reportes, estadísticas y listas de trabajo, y ya no se podrá '
      'cambiar. Si movió efectivo, se devuelve solo a la caja de donde salió. No se puede deshacer.';
  static const voidReasonLabel = 'Motivo *';
  static const voidedDone = 'Remesa anulada';

  // Sharing a remittance as text (REQ-025)
  static const copy = 'Copiar';
  static const share = 'Compartir';
  static const remittanceCopied = 'Remesa copiada';
  static const shareVoided = 'ANULADA';
  static const shareRemittance = 'Remesa';
  static const shareDelivery = 'Entrega a domicilio';
  static const shareBeneficiary = 'Beneficiario';
  static const sharePhone = 'Teléfono';
  static const shareAddress = 'Dirección';
  static const shareReference = 'Referencia';
  static const shareToDeliver = 'Entregar';
  static const shareToCollect = 'Recoger';
  static const shareExpectedDate = 'Fecha prevista';

  // Who did what (REQ-024)
  static String by(String name) => 'por $name';
  static const bySystem = 'por el sistema';
  static const delivery = 'Entrega';
  static const pickup = 'Recogida';

  // On the house: deliveries without a fee
  static const onTheHouse = 'Por la casa';
  static const onTheHouseCheckbox = 'Por la casa (sin comisión)';
  static const onTheHouseCheckboxHelp =
      'No se cobra comisión; la tasa y el monto mínimo son los de siempre. No se puede cambiar después.';
  static const onTheHouseReason = 'Motivo de por la casa';
  static const onTheHouseReasonHint = 'Por ejemplo: familiar del dueño';
  static const onTheHouseReasonRequired = 'Escribe el motivo';
  static String onTheHouseReasonTooLong(int max) => 'Como mucho $max caracteres';
  static const waivedFee = 'Comisión no cobrada';
  static const registerOnTheHouse = 'Registrar por la casa';
  static const onTheHouseNotQuoted =
      'El servidor no aplicó «por la casa» en la cotización. Recarga la página o avisa al administrador.';
}
