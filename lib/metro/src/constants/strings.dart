// argument flags
const String fileOption = 'file';
const String helpFlag = 'help';
const String forceFlag = 'force';
const String controllerFlag = 'controller';
const String modelFlag = 'model';
const String jsonFlag = 'json';
const String urlFlag = 'url';
const String authPageFlag = 'auth';
const String initialPageFlag = 'initial';
const String bottomNavFlag = 'bottom-nav';

// options
const String postmanCollectionOption = 'postman';
const String commandCategoryOption = 'category';
const String parentOption = 'parent';

// folders
const String yamlPath = 'pubspec.yaml';
const String controllersFolder = 'lib/app/controllers';
const String widgetsFolder = 'lib/resources/widgets';
const String pagesFolder = 'lib/resources/pages';
const String modelsFolder = 'lib/app/models';
const String providerFolder = 'lib/app/providers';
const String formsFolder = 'lib/app/forms';
const String eventsFolder = 'lib/app/events';
const String networkingFolder = 'lib/app/networking';
const String networkingInterceptorsFolder =
    'lib/app/networking/dio/interceptors';
const String bootstrapFolder = 'lib/bootstrap';
const String configFolder = 'lib/config';
const String commandsFolder = 'lib/app/commands';
const String seedersFolder = 'lib/app/seeders';
const String routeGuardsFolder = 'lib/routes/guards';
const String screenPoliciesFolder = 'lib/app/policies';
const String langFolder = 'lang';

// import paths
String makeImportPathModel(String name, {String creationPath = ""}) =>
    "import '/app/models/${creationPath != "" ? "$creationPath/" : ""}$name.dart';";
String makeImportPathApiService(String name, {String creationPath = ""}) =>
    "import '/app/networking/${creationPath != "" ? "$creationPath/" : ""}${name}_api_service.dart';";
String makeImportPathEvent(String name, {String creationPath = ""}) =>
    "import '/app/events/${creationPath != "" ? "$creationPath/" : ""}${name}_event.dart';";
String makeImportPathSeeder(String name, {String creationPath = ""}) =>
    "import '/app/seeders/${creationPath != "" ? "$creationPath/" : ""}${name}_seeder.dart';";
String makeImportPathProviders(String name, {String creationPath = ""}) =>
    "import '/app/providers/${creationPath != "" ? "$creationPath/" : ""}${name}_provider.dart';";

// package commands
const String packageCommandsManifest = 'metro_commands.json';
const String packageConfigPath = '.dart_tool/package_config.json';
