import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/student/schedule/application/personal_exams.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/personal_exam.dart';

void main() {
  for (final tab in ExamTab.values) {
    test(
      'reads every protected ${tab.name} page and stops on generation change',
      () async {
        final dio = Dio();
        final pages = <int>[];
        var active = true;
        var expire = false;
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              expect(request.path, '/api/timetable/exams/my');
              expect(request.method, 'GET');
              expect(
                request.extra[sessionPolicyExtraKey],
                SessionRequestPolicy.protected,
              );
              expect(request.queryParameters['tab'], tab.name);
              final page = request.queryParameters['page'] as int;
              pages.add(page);
              if (expire) active = false;
              handler.resolve(
                Response<Map<String, dynamic>>(
                  requestOptions: request,
                  statusCode: 200,
                  data: {
                    'success': true,
                    'data': {
                      'total': 101,
                      'items': List.generate(
                        page == 1 ? 100 : 1,
                        (i) => examRow('$page-$i'),
                      ),
                    },
                  },
                ),
              );
            },
          ),
        );
        final api = ApiHandler(dio);
        final result = await loadExamPages(api, tab, () => active);
        expect(result.length, 101);
        expect(pages, [1, 2]);
        expire = true;
        await expectLater(
          loadExamPages(api, tab, () => active),
          throwsStateError,
        );
        expect(pages, [1, 2, 1]);
      },
    );
  }
}
