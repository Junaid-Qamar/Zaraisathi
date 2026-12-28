import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/core/theme/app_theme.dart';
import 'package:zarai_saathi/models/crop_model.dart';
import 'package:zarai_saathi/models/farm_model.dart';
import 'package:zarai_saathi/models/irrigation_model.dart';
import 'package:zarai_saathi/services/irrigation/weather_water_balance.dart';
import 'package:zarai_saathi/services/location/farm_location.dart';
import 'package:zarai_saathi/services/weather/weather_service.dart';
import 'package:zarai_saathi/views/shared/farm_weather_panel.dart';
import 'package:zarai_saathi/views/farmer/farmer_dashboard_view.dart';

const farm = FarmModel(id:'farm',userId:'farmer',name:'Wheat field',village:'Chak 1',
  district:'Sahiwal',province:'Punjab',area:2,unit:LandUnit.acre,soil:SoilType.loam,
  waterSource:WaterSource.canal,latitude:31.52555,longitude:74.34444);
final crop = CropModel(id:'crop',userId:'farmer',farmId:'farm',type:CropType.wheat,area:1,
  plantingDate:DateTime(2026,11,1),harvestDate:DateTime(2027,4,1),stage:GrowthStage.vegetative);
final payload = <String,dynamic>{'daily':{
  'time':['2026-12-28','2026-12-29','2026-12-30'],
  'temperature_2m_max':[20,21,22],'temperature_2m_min':[8,9,10],
  'precipitation_sum':[0,4,0],'precipitation_probability_max':[0,80,0],
  'et0_fao_evapotranspiration':[3,4,5],'weather_code':[0,61,0],'wind_speed_10m_max':[10,12,10],
}};
class FakeWeather implements WeatherService {
  int calls=0;
  bool fail=false;
  @override
  Future<FarmForecast> fetch(FarmCoordinates point) async {
    calls++;
    if (fail) throw StateError('offline');
    return OpenMeteoWeatherService.parse(payload,DateTime(2026,12,28));
  }
}
void main() {
  testWidgets('dashboard weather fetches actual service data only after tap', (tester) async {
    final service = FakeWeather();
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: DashboardWeatherOverview(farms: const [farm], service: service)))));
    await tester.pumpAndSettle();
    expect(service.calls, 0);
    final load = find.byKey(const ValueKey('dashboard-load-weather'));
    await tester.ensureVisible(load);
    await tester.tap(load);
    await tester.pumpAndSettle();
    expect(service.calls, 1);
    expect(find.text('20° / 8° C'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('weather validation and water calculation use real units',(){
    final forecast=OpenMeteoWeatherService.parse(payload,DateTime(2026,12,28));
    final result=WeatherWaterBalance.estimate(farm,crop,forecast.days)!;
    expect(result.litres,closeTo((12*.85-2)*4046.86,.001));
    final point=FarmCoordinates.fromValues(farm.latitude,farm.longitude)!;
    final uri=OpenMeteoWeatherService.forecastUri(point);
    expect(uri.queryParameters['latitude'],'31.53');
    expect(uri.queryParameters['longitude'],'74.34');
    expect(uri.queryParameters['timezone'],'Asia/Karachi');
    expect(WeatherWaterBalance.estimate(farm,crop.withStage(GrowthStage.harvested,DateTime.now()),forecast.days),isNull);
    final bad=Map<String,dynamic>.from(payload['daily'] as Map);
    bad['precipitation_sum']=[0,null,0];
    expect(()=>OpenMeteoWeatherService.parse({'daily':bad},DateTime.now()),throwsFormatException);
  });
  test('recorded water comparison excludes estimates and requires both periods',(){
    final now=DateTime(2026,12,28);
    WaterRecordModel record(DateTime date,double litres,{bool estimate=false}) =>
      WaterRecordModel(userId:'farmer',farmId:'farm',cropId:'crop',date:date,litres:litres,isEstimate:estimate);
    final records=[record(DateTime(2026,12,4),1000),record(DateTime(2026,12,20),750),
      record(DateTime(2026,12,21),1234,estimate:true)];
    final comparison=RecordedWaterComparison.forCrop(records,'crop',now)!;
    expect(comparison.difference,250);
    expect(comparison.percent,25);
    expect(RecordedWaterComparison.forCrop(records.take(1).toList(),'crop',now),isNull);
  });
  for(final (width,locale) in [(360.0,const Locale('en')),(1300.0,const Locale('ur'))]){
    testWidgets('forecast loads only on consent and displays data at $width', (tester) async {
      tester.view.devicePixelRatio=1;
      tester.view.physicalSize=Size(width,900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final weather=FakeWeather();
      await tester.pumpWidget(MaterialApp(theme:AppTheme.light,locale:locale,
        localizationsDelegates:AppLocalizations.localizationsDelegates,
        supportedLocales:AppLocalizations.supportedLocales,
        home:Scaffold(body:SingleChildScrollView(child:FarmWeatherPanel(farm:farm,crops:[crop],service:weather)))));
      await tester.pumpAndSettle();
      expect(weather.calls,0);
      final button=find.byKey(const ValueKey('load-farm-weather'));
      await tester.ensureVisible(button); await tester.tap(button); await tester.pumpAndSettle();
      expect(weather.calls,1);
      expect(find.text('20° / 8° C'),findsOneWidget);
      expect(find.byKey(const ValueKey('temperature-range-chart')), findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
}
