/// Base use case interfaces.
///
/// Every use case follows a consistent execute() pattern to make testing
/// and dependency injection uniform.
library use_case_base;

import 'package:personal_finance_autopilot/core/result/result.dart';

/// A use case with typed input and output.
abstract interface class UseCase<Input, Output> {
  Future<Result<Output>> execute(Input params);
}

/// A use case with no input parameters.
abstract interface class NoParamUseCase<Output> {
  Future<Result<Output>> execute();
}

/// A use case that returns a [Stream] instead of a [Future].
abstract interface class StreamUseCase<Input, Output> {
  Stream<Output> execute(Input params);
}

/// Convenience: use case with no params that streams.
abstract interface class NoParamStreamUseCase<Output> {
  Stream<Output> execute();
}
