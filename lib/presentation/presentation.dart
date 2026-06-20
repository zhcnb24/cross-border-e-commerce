class OperationState {
  const OperationState({
    this.isBusy = false,
    this.message,
  });

  final bool isBusy;
  final String? message;

  OperationState copyWith({
    bool? isBusy,
    String? message,
  }) {
    return OperationState(
      isBusy: isBusy ?? this.isBusy,
      message: message ?? this.message,
    );
  }
}
