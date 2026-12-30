const knownRefillStatuses = <String>{
  'PENDING',
  'APPROVED',
  'DISPATCHED',
  'RECEIVED',
  'COMPLETED',
  'REJECTED',
};

bool isKnownRefillStatus(String status) => knownRefillStatuses.contains(status);

bool isRefillActiveStatus(String status) =>
    status == 'PENDING' ||
    status == 'APPROVED' ||
    status == 'DISPATCHED' ||
    status == 'RECEIVED';

bool isRefillProcessingStatus(String status) =>
    status == 'APPROVED' || status == 'DISPATCHED' || status == 'RECEIVED';

bool canReceiveRefillStatus(String status) => status == 'DISPATCHED';

bool shouldIgnoreRefillTransition(String current, String next) {
  if (current == 'COMPLETED' || current == 'REJECTED') {
    return true;
  }
  if (current == 'RECEIVED' && next != 'COMPLETED') {
    return true;
  }
  if (current == 'DISPATCHED' && (next == 'PENDING' || next == 'APPROVED')) {
    return true;
  }
  return false;
}
