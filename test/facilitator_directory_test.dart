import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/core/routes/app_routes.dart';
import 'package:zarai_saathi/core/theme/app_theme.dart';
import 'package:zarai_saathi/models/user_model.dart';
import 'package:zarai_saathi/viewmodels/live_list.dart';
import 'package:zarai_saathi/views/facilitator/facilitator_home_view.dart';

const _active = UserModel(uid:'f1',name:'Bilal Farmer',email:'',phone:'03000000000',
  village:'Chak 21',district:'Sahiwal',role:UserRole.farmer,status:AccountStatus.active);
const _inactive = UserModel(uid:'f2',name:'Suspended Farmer',email:'',phone:'',
  village:'Chak 22',district:'Multan',role:UserRole.farmer,status:AccountStatus.suspended);

void main() {
  for(final size in [const Size(320,740), const Size(1400,1000)]) {
    testWidgets('facilitator opens assigned farmer chat and searches at ${size.width}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final data=LiveList<UserModel>(Stream.value([_active,_inactive]));
      addTearDown(data.dispose);
      String? selected;
      String? route;
      int registrations=0;
      await tester.pumpWidget(ChangeNotifierProvider.value(value:data,child:MaterialApp(
        theme:AppTheme.light,localizationsDelegates:AppLocalizations.localizationsDelegates,
        supportedLocales:AppLocalizations.supportedLocales,home:Scaffold(
          body:FacilitatorDirectoryPanel(onOpen:(farmer,target){selected=farmer.uid;route=target;},
            onRegister:()=>registrations++)))));
      await tester.pumpAndSettle();
      final text=lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(text.registerFarmer));
      expect(registrations,1);
      final chat=find.byKey(const ValueKey('facilitator-chat-f1'));
      await tester.scrollUntilVisible(chat,180,
        scrollable: find.descendant(of:find.byKey(const ValueKey('facilitator-directory-list')), matching:find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      expect(find.text('Suspended Farmer'),findsNothing);
      await tester.tap(chat);
      expect(selected,'f1');
      expect(route,AppRoutes.askAdvisor);
      final search=find.byKey(const ValueKey('facilitator-farmer-search'));
      await tester.ensureVisible(search);
      await tester.enterText(search,'Multan');
      await tester.pumpAndSettle();
      expect(find.text('Bilal Farmer'),findsNothing);
      expect(tester.takeException(),isNull);
    });
  }
}
