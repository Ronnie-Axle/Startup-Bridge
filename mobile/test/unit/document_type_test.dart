import 'package:flutter_test/flutter_test.dart';
import 'package:startup_bridge/data/repositories/document_repository.dart';

void main() {
  test('document types serialize using the backend enum values', () {
    expect(DocumentType.businessPlan.value, 'business_plan');
    expect(DocumentType.registrationCert.value, 'registration_cert');
    expect(DocumentType.environmentalImpact.value, 'environmental_impact');
  });
}
