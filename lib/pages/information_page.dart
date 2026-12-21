import 'package:material_ui/material_ui.dart';

import '../app_grab_app.dart';
import '../widgets/info_cards.dart';

/// The Information tab: app version, Contact, and Responses.
class InformationPage extends StatelessWidget {
  const InformationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppGrabControllerScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            subtitle: Text(
              'App Grab collects Flutter release files into organized project '
              'folders.'
              '${controller.appVersion.isEmpty ? '' : ' Version ${controller.appVersion}.'}',
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.cloud_upload_outlined),
            title: const Text('Upload App Data'),
            subtitle: Text(
              controller.appDataStatus.isEmpty
                  ? 'Send this app\'s name, package, developer, and build date '
                        'to stefanronnkvist.com.'
                  : controller.appDataStatus,
            ),
            trailing: controller.uploadingAppData
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.file_upload_outlined),
            onTap: controller.uploadingAppData ? null : controller.uploadAppData,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('Contact'),
            subtitle: const Text(
              'Open the support form on stefanronnkvist.com.',
            ),
            trailing: const Icon(Icons.open_in_new),
            onTap: controller.openContact,
          ),
        ),
        if (controller.supportError.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          BannerCard(title: 'Support', body: controller.supportError),
        ],
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.forum_outlined),
            title: const Text('Responses'),
            subtitle: const Text(
              'Fetch submissions associated with this app package.',
            ),
            trailing: controller.loadingSubmissions
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
            onTap: controller.loadingSubmissions
                ? null
                : controller.loadSubmissions,
          ),
        ),
        const SizedBox(height: 8),
        if (controller.submissions.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.inbox_outlined),
              title: Text('No inquiries available'),
            ),
          )
        else
          ...controller.submissions.map(
            (item) => Card(
              child: ListTile(
                leading: const Icon(Icons.mark_email_unread_outlined),
                title: Text(
                  item.name.isEmpty
                      ? (item.email.isEmpty ? 'Response' : item.email)
                      : item.name,
                ),
                subtitle: Text(
                  <String>[
                    if (item.email.isNotEmpty) item.email,
                    if (item.message.isNotEmpty) item.message,
                    if (item.response.isNotEmpty) 'Reply: ${item.response}',
                  ].join('\n'),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
