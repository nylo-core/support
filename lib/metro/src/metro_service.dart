import 'dart:convert';
import 'dart:io';

import '/metro/ny_metro.dart';

import 'package:recase/recase.dart';

class MetroService {
  /// Runs a command from the terminal. [menu] lists the runnable commands.
  /// Returns the exit code; an action that does not return an int counts as 0.
  static Future<int> runCommand(
    List<String> arguments, {
    required List<NyCommand?> allCommands,
    required String menu,
  }) async {
    List<String> argumentsForAction = arguments.toList();

    if (argumentsForAction.isEmpty) {
      MetroConsole.writeInBlack(menu);
      return 0;
    }

    List<String> argumentSplit = arguments[0].split(":");

    if (argumentSplit.isEmpty || argumentSplit.length <= 1) {
      MetroConsole.writeInBlack('Invalid arguments $arguments');
      exit(2);
    }

    String type = argumentSplit[0];
    String action = argumentSplit[1];

    NyCommand? nyCommand = allCommands.firstWhereOrNull(
      (command) => type == command?.category && command?.name == action,
    );

    if (nyCommand == null) {
      MetroConsole.writeInBlack('Invalid arguments $arguments');
      exit(1);
    }

    argumentsForAction.removeAt(0);
    final dynamic result = await nyCommand.action!(argumentsForAction);
    return result is int ? result : 0;
  }

  /// Creates a new Controller.
  static Future makeController(
    String className,
    String value, {
    String folderPath = controllersFolder,
    bool forceCreate = false,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?controller)'), "");
    ReCase nameReCase = ReCase(name);

    // create missing directories in the project
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    // create file path
    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: className,
      prefix: "controller",
      creationPath: creationPath,
    );

    await _makeDirectory(folderPath);
    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);

    String classImport =
        "import '/app/controllers/${creationPath != null ? '$creationPath/' : ''}${nameReCase.snakeCase}_controller.dart';";

    await MetroService.addToConfig(
      configName: "decoders",
      classImport: classImport,
      createTemplate: (file) {
        String controllerName = "${nameReCase.pascalCase}Controller";
        if (file.contains(controllerName)) {
          return "";
        }

        if (file.contains("final Map<Type, dynamic> controllers")) {
          RegExp reg = RegExp(
            r'final Map<Type, dynamic> controllers = \{([^}]*)\};',
          );
          final String? match = _getFirstRegexMatch(reg, file);
          if (match == null) return file;
          String temp =
              """
final Map<Type, dynamic> controllers = {$match
  $controllerName: () => $controllerName(),
};""";

          return file.replaceFirst(reg, temp);
        }

        if (file.contains(
          "final Map<Type, BaseController Function()> controllers",
        )) {
          RegExp reg = RegExp(
            r'final Map<Type, BaseController Function\(\)> controllers = \{([^}]*)\};',
          );
          final String? match = _getFirstRegexMatch(reg, file);
          if (match == null) return file;
          String temp =
              """
final Map<Type, BaseController Function()> controllers = {$match
  $controllerName: () => $controllerName(),
};""";

          return file.replaceFirst(reg, temp);
        }

        RegExp reg = RegExp(
          r'final Map<Type, BaseController> controllers = \{([^}]*)\};',
        );
        final String? match = _getFirstRegexMatch(reg, file);
        if (match == null) return file;
        String temp =
            """
final Map<Type, BaseController> controllers = {$match
  $controllerName: $controllerName(),
};""";

        return file.replaceFirst(reg, temp);
      },
    );

    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final linkText = '${nameReCase.snakeCase}_controller';
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Controller] $link created 🎉');
      },
    );
  }

  /// Finds the class name from a [className] from a String
  /// and returns a [MetroProjectFile] object.
  static MetroProjectFile createMetroProjectFile(
    String className, {
    Pattern prefix = "",
  }) {
    String name = className.replaceAll(prefix, "");
    String? creationPath;

    if (name.contains("/")) {
      List<String> pathSegments = Uri.parse(name).pathSegments.toList();
      name = pathSegments.removeLast();
      creationPath = pathSegments.join("/");
    }
    return MetroProjectFile(name, creationPath: creationPath);
  }

  /// Create directories from a [creationPath].
  static Future<void> createDirectoriesFromCreationPath(
    String? creationPath,
    String folder,
  ) async {
    if (creationPath != null) {
      for (String segment in creationPath.split("/").toList()) {
        await MetroService.makeDirectory("$folder/$segment");
        folder += '/$segment';
      }
    }
  }

  /// Create a file path.
  static String createPathForDartFile({
    required String folderPath,
    required String className,
    String? prefix,
    String? creationPath,
  }) {
    if (prefix != null) {
      prefix = "_$prefix";
    } else {
      prefix = "";
    }
    return '$folderPath/${creationPath != null ? '$creationPath/' : ''}${className.snakeCase}$prefix.dart';
  }

  /// Creates a new Page.
  static Future<void> makePage(
    String className,
    String value, {
    String folderPath = pagesFolder,
    bool forceCreate = false,
    bool addToRoute = true,
    bool isInitialPage = false,
    bool isAuthPage = false,
    String? creationPath,
  }) async {
    String name = className.snakeCase.replaceAll(RegExp(r'(_?page)'), "");

    // create missing directories in the project
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    // create file path
    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: "page",
      creationPath: creationPath,
    );

    await _makeDirectory(folderPath);
    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final linkText = '${name.snakeCase}_page';
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Page] $link created 🎉');
      },
    );

    // add to router
    if (addToRoute == false) return;

    String classImport =
        "import '/resources/pages/${creationPath != null ? '$creationPath/' : ''}${name.snakeCase}_page.dart';";

    await addToRouter(
      classImport: classImport,
      createTemplate: (file) {
        String strAuthPage = "";
        if (isAuthPage) {
          strAuthPage = ", authenticatedRoute: true";
        }
        String strInitialPage = "";
        if (isInitialPage) {
          strInitialPage = ", initialRoute: true";
        }

        String routeName =
            'router.add(${name.pascalCase}Page.path$strAuthPage$strInitialPage);';
        if (file.contains(routeName)) {
          return "";
        }

        RegExp reg = RegExp(r'\}\);(?![\s\S]*\}\);)');

        return file.replaceFirst(reg, "      $routeName\n});");
      },
    );
  }

  /// Creates a new Navigation Hub.
  static Future<void> makeNavigationHub(
    String className,
    String value, {
    String folderPath = pagesFolder,
    bool forceCreate = false,
    bool addToRoute = true,
    bool isInitialPage = false,
    bool isAuthPage = false,
    String? creationPath,
  }) async {
    String name = className.snakeCase.replaceAll(
      RegExp(r'(_?navigation_hub)'),
      "",
    );

    // create missing directories in the project
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    // create file path
    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: "navigation_hub",
      creationPath: creationPath,
    );

    await _makeDirectory(folderPath);
    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final linkText = '${name.snakeCase}_navigation_hub';
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Navigation Hub] $link created 🎉');
      },
    );

    // add to router
    if (addToRoute == false) return;

    String classImport =
        "import '/resources/pages/${creationPath != null ? '$creationPath/' : ''}${name.snakeCase}_navigation_hub.dart';";

    await addToRouter(
      classImport: classImport,
      createTemplate: (file) {
        String strAuthPage = "";
        if (isAuthPage) {
          strAuthPage = ", authenticatedRoute: true";
        }
        String strInitialPage = "";
        if (isInitialPage) {
          strInitialPage = ", initialRoute: true";
        }

        String routeName =
            'router.add(${name.pascalCase}NavigationHub.path$strAuthPage$strInitialPage);';
        if (file.contains(routeName)) {
          return "";
        }

        RegExp reg = RegExp(r'\}\);(?![\s\S]*\}\);)');

        return file.replaceFirst(reg, "      $routeName\n});");
      },
    );
  }

  /// Runs a process
  static Future<int> runProcess(String command) async {
    List<String> commands = command.split(" ");

    final List<String> processArguments = commands
        .getRange(1, commands.length)
        .toList();

    // `ProcessStartMode.inheritStdio` hands the parent's stdin/stdout/stderr
    // file descriptors to the child directly. Previously this code wired the
    // streams up with `stdin.pipe(process.stdin)`, which left the parent's
    // stdin in a "consumed" state after the child exited and broke any
    // subsequent `readLineSync`-based prompt.
    final Process process = await Process.start(
      commands.first,
      processArguments,
      runInShell: true,
      mode: ProcessStartMode.inheritStdio,
    );

    final int exitCode = await process.exitCode;

    if (exitCode != 0) {
      MetroConsole.writeInRed("Error: $exitCode");
    }

    return exitCode;
  }

  /// Runs [executable] with [arguments] (as a list, so spaces survive), sharing
  /// the terminal's stdio, and returns its exit code.
  static Future<int> runProcessWithArguments(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    final Process process = await Process.start(
      executable,
      arguments,
      runInShell: true,
      workingDirectory: workingDirectory,
      mode: ProcessStartMode.inheritStdio,
    );

    return await process.exitCode;
  }

  /// Add a package to your pubspec.yaml file.
  static Future<void> addPackage(
    String package, {
    String? version,
    bool dev = false,
  }) async {
    String command = "dart pub add";
    if (dev) {
      command += " --dev";
    }
    command += " $package";
    if (version != null) {
      command += ":$version";
    }
    await runProcess(command);
  }

  /// Add a packages to your pubspec.yaml file.
  static Future<void> addPackages(
    List<String> packages, {
    bool dev = false,
  }) async {
    String command = "dart pub add";
    if (dev) {
      command += " --dev";
    }
    command += " ${packages.join(" ")}";
    await runProcess(command);
  }

  /// Creates a new Model.
  static Future<void> makeModel(
    String className,
    String value, {
    String folderPath = modelsFolder,
    bool forceCreate = false,
    bool addToConfig = true,
    bool? skipIfExist = false,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?model)'), "");
    ReCase nameReCase = ReCase(name);

    // create missing directories in the project
    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    // create file path
    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      creationPath: creationPath,
    );

    if (skipIfExist == true) {
      if (await hasFile(filePath)) return;
    }
    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final String linkText = nameReCase.snakeCase;
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Model] $link created 🎉');
      },
    );

    if (addToConfig == false) return;

    String classImport = makeImportPathModel(
      nameReCase.snakeCase,
      creationPath: creationPath ?? "",
    );

    await MetroService.addToConfig(
      configName: "decoders",
      classImport: classImport,
      createTemplate: (file) {
        String modelName = nameReCase.pascalCase;

        if (usesDecodersList(file)) {
          return addToDecodersList(file, '  Decode($modelName.fromJson),\n') ??
              file;
        }
        return addToModelDecoders(file, """
  List<$modelName>: (data) => List.from(data).map((json) => $modelName.fromJson(json)).toList(),

  $modelName: (data) => $modelName.fromJson(data),
""") ??
            file;
      },
    );
  }

  /// Creates a new Stateless Widget.
  static Future<void> makeStatelessWidget(
    String className,
    String value, {
    String folderPath = widgetsFolder,
    bool forceCreate = false,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?widget)'), "");
    ReCase nameReCase = ReCase(name);

    // create missing directories in the project
    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    // create file path
    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: "widget",
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final String linkText = nameReCase.snakeCase;
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Stateless Widget] $link created 🎉');
      },
    );
  }

  /// Creates a new config file.
  static Future<void> makeConfig(
    String configName,
    String value, {
    String folderPath = configFolder,
    bool forceCreate = false,
    String? creationPath,
  }) async {
    String name = configName.replaceAll(RegExp(r'(_?config)'), "");

    // create missing directories in the project
    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    // create file path
    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final String linkText = name.snakeCase;
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Config] $link created 🎉');
      },
    );
  }

  /// Creates a new command file.
  static Future<void> makeCommand(
    String commandName,
    String value, {
    String folderPath = commandsFolder,
    bool forceCreate = false,
    String? creationPath,
    String? category,
  }) async {
    String name = commandName.replaceAll(RegExp(r'(_?command)'), "");
    ReCase nameReCase = ReCase(name);

    // create missing directories in the project
    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    // Check commands.json file exists
    String customCommandsFilePath = "$folderPath/commands.json";
    if (!await hasFile(customCommandsFilePath)) {
      await _createNewFile(customCommandsFilePath, "[]");
    }

    // create file path
    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      creationPath: creationPath,
    );
    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () async {
        final String linkText = name.snakeCase;
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Command] $link created 🎉');
      },
    );

    // Add to commands.json
    String commandJson = jsonEncode({
      "name": nameReCase.snakeCase,
      "category": category ?? "app",
      "script": "${nameReCase.snakeCase}.dart",
    });

    try {
      File file = File(customCommandsFilePath);

      String customCommandsFile = await loadAsset(customCommandsFilePath);

      List<dynamic> commands = jsonDecode(customCommandsFile);
      if (!commands.any((command) => command["name"] == nameReCase.snakeCase)) {
        commands.add(jsonDecode(commandJson));
      }
      String updatedCommands = jsonEncode(commands);

      // format json file
      String formattedJson = const JsonEncoder.withIndent('  ')
          .convert(jsonDecode(updatedCommands));

      await file.writeAsString(formattedJson);
    } catch (e) {
      MetroConsole.writeInRed(
        '[Command] ${name.snakeCase} failed to create command: $e',
      );
      return;
    }
  }

  /// Creates a new Stateful Widget.
  static Future<void> makeStatefulWidget(
    String className,
    String value, {
    String folderPath = widgetsFolder,
    bool forceCreate = false,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?widget)'), "");

    // create missing directories in the project
    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    // create file path
    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: 'widget',
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final String linkText = name.snakeCase;
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Stateful Widget] $link created 🎉');
      },
    );
  }

  /// Creates a new Journey Widget.
  static Future<void> makeJourneyWidget(
    String className,
    String value, {
    String folderPath = widgetsFolder,
    bool forceCreate = false,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?widget)'), "");

    // create missing directories in the project
    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    // create file path
    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: 'widget',
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final String linkText = name.snakeCase;
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Journey Widget] $link created 🎉');
      },
    );
  }

  /// Creates a new State Managed Widget.
  static Future<void> makeStateManagedWidget(
    String className,
    String value, {
    String folderPath = widgetsFolder,
    bool forceCreate = false,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?widget)'), "");

    // create missing directories in the project
    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    // create file path
    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: 'widget',
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final String linkText = name.snakeCase;
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[State Managed Widget] $link created 🎉');
      },
    );
  }

  /// Create a new Interceptor.
  static Future<void> makeInterceptor(
    String className,
    String value, {
    String folderPath = networkingInterceptorsFolder,
    bool forceCreate = false,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?interceptor)'), "");

    // create missing directories in the project
    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    // create file path
    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: 'interceptor',
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final linkText = '${name.snakeCase}_interceptor';
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Interceptor] $link created 🎉');
      },
    );
  }

  /// Creates a new Provider.
  static Future<void> makeProvider(
    String className,
    String value, {
    String folderPath = providerFolder,
    bool forceCreate = false,
    bool addToConfig = true,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?provider)'), "");

    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: "provider",
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final linkText = '${name.snakeCase}_provider';
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Provider] $link created 🎉');
      },
    );

    if (addToConfig == false) return;

    String classImport = makeImportPathProviders(
      name.snakeCase,
      creationPath: creationPath ?? "",
    );

    await MetroService.addToConfig(
      configName: "providers",
      classImport: classImport,
      createTemplate: (file) {
        String providerName = "${name.pascalCase}Provider";

        RegExp reg = RegExp(
          r'final Map<Type, NyProvider> providers = \{([^}]*)\};',
        );
        final String? match = _getFirstRegexMatch(reg, file);
        if (match == null) return file;
        String template =
            """
final Map<Type, NyProvider> providers = {$match
  $providerName: $providerName(),
};""";

        return file.replaceFirst(reg, template);
      },
    );
  }

  /// Creates a new Route Guard.
  static Future<void> makeRouteGuard(
    String className,
    String value, {
    String folderPath = routeGuardsFolder,
    bool forceCreate = false,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?route_guard)'), "");

    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: "route_guard",
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final String linkText = name.snakeCase;
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Route Guard] $link created 🎉');
      },
    );
  }

  /// Creates a new screen policy in `lib/app/policies/`.
  static Future<void> makeScreenPolicy(
    String className,
    String value, {
    String folderPath = screenPoliciesFolder,
    bool forceCreate = false,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?screen_policy)'), "");

    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: "screen_policy",
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final String linkText = name.snakeCase;
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Screen Policy] $link created 🎉');
      },
    );
  }

  /// Creates a new Form.
  static Future<void> makeForm(
    String className,
    String value, {
    String folderPath = formsFolder,
    bool forceCreate = false,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?form)'), "");

    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: "form",
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final String linkText = name.snakeCase;
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Form] $link created 🎉');
      },
    );
  }

  /// Creates a new Director.
  static Future makeDirectory(String folderPath) async =>
      await _makeDirectory(folderPath);

  /// Creates a new Event.
  static Future<void> makeEvent(
    String className,
    String value, {
    String folderPath = eventsFolder,
    bool forceCreate = false,
    bool addToConfig = true,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?event)'), "");

    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: "event",
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final linkText = '${name.snakeCase}_event';
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Event] $link created 🎉');
      },
    );

    String classImport = makeImportPathEvent(
      name.snakeCase,
      creationPath: creationPath ?? "",
    );
    await MetroService.addToConfig(
      configName: "events",
      classImport: classImport,
      createTemplate: (file) {
        String eventName = "${name.pascalCase}Event";

        RegExp reg = RegExp(r'final Map<Type, NyEvent> events = \{([^}]*)\};');
        final String? match = _getFirstRegexMatch(reg, file);
        if (match == null) return file;
        String template =
            """final Map<Type, NyEvent> events = {$match
  $eventName: $eventName(),
  };""";

        return file.replaceFirst(reg, template);
      },
    );
  }

  /// Creates a new seeder in `lib/app/seeders`.
  ///
  /// Registering it with the app is left to the caller.
  static Future<String> makeSeeder(
    String className,
    String value, {
    String folderPath = seedersFolder,
    bool forceCreate = false,
    String? creationPath,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?seeder)'), "");

    await _makeDirectory(folderPath);
    await createDirectoriesFromCreationPath(creationPath, folderPath);

    String filePath = createPathForDartFile(
      folderPath: folderPath,
      className: name,
      prefix: "seeder",
      creationPath: creationPath,
    );

    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final linkText = '${name.snakeCase}_seeder';
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[Seeder] $link created 🎉');
      },
    );
    return filePath;
  }

  /// Creates a new API service.
  static Future<void> makeApiService(
    String className,
    String value, {
    String folderPath = networkingFolder,
    bool forceCreate = false,
    bool addToConfig = true,
  }) async {
    String name = className.replaceAll(RegExp(r'(_?api_service)'), "");

    String filePath = '$folderPath/${name.snakeCase}_api_service.dart';

    await _makeDirectory(folderPath);
    await _checkIfFileExists(filePath, shouldForceCreate: forceCreate);
    await _createNewFile(
      filePath,
      value,
      onSuccess: () {
        final linkText = '${name.snakeCase}_api_service';
        final String link = MetroConsole.hyperlink(linkText, filePath);
        MetroConsole.writeInGreen('[API Service] $link created 🎉');
      },
    );

    if (addToConfig == false) return;

    String classImport = makeImportPathApiService(name.snakeCase);
    await MetroService.addToConfig(
      configName: "decoders",
      classImport: classImport,
      createTemplate: (file) {
        String apiServiceName = "${name.pascalCase}ApiService";

        if (file.contains("final Map<Type, dynamic> apiDecoders =")) {
          RegExp reg = RegExp(
            r'final Map<Type, dynamic> apiDecoders = \{([^}]*)\};',
          );
          final String? match = _getFirstRegexMatch(reg, file);
          if (match == null) return file;
          String temp =
              """
final Map<Type, dynamic> apiDecoders = {$match
  $apiServiceName: $apiServiceName(),
};""";

          return file.replaceFirst(reg, temp);
        }

        if (file.contains("final Map<Type, BaseApiService> apiDecoders =")) {
          RegExp reg = RegExp(
            r'final Map<Type, BaseApiService> apiDecoders = \{([^}]*)\};',
          );
          final String? match = _getFirstRegexMatch(reg, file);
          if (match == null) return file;
          String temp =
              """
final Map<Type, BaseApiService> apiDecoders = {$match
  $apiServiceName: $apiServiceName(),
};""";

          return file.replaceFirst(reg, temp);
        }

        if (file.contains("final Map<Type, NyApiService> apiDecoders =")) {
          RegExp reg = RegExp(
            r'final Map<Type, NyApiService> apiDecoders = \{([^}]*)\};',
          );
          final String? match = _getFirstRegexMatch(reg, file);
          if (match == null) return file;
          String temp =
              """
final Map<Type, NyApiService> apiDecoders = {$match
  $apiServiceName: $apiServiceName(),
};""";

          return file.replaceFirst(reg, temp);
        }

        return file;
      },
    );
  }

  /// Check if a file exist by passing in a [path].
  static Future<bool> hasFile(String path) async => await File(path).exists();

  /// Attempts to replace a file. Provide a [configName] to select which file to replace.
  /// Then you can use the callback [originalFile] to get the file and manipulate it.
  static Future<void> addToConfig({
    required String configName,
    required String classImport,
    required String Function(String originalFile) createTemplate,
  }) async {
    // add it to the decoder config
    String filePath = "lib/bootstrap/$configName.dart";
    String originalFile = await loadAsset(filePath);

    if (originalFile.contains(classImport)) {
      return;
    }

    // create new file
    String fileCreated = createTemplate(originalFile);
    if (fileCreated == "") {
      return;
    }

    // Add import
    fileCreated = "$classImport\n$fileCreated";

    // save new file
    final File file = File(filePath);
    await file.writeAsString(fileCreated);
  }

  /// Attempts to replace a file. Provide a [routerName] to select which file to replace.
  /// Then you can use the callback [originalFile] to get the file and manipulate it.
  static Future<void> addToRouter({
    String routerName = "router",
    required String classImport,
    required String Function(String originalFile) createTemplate,
  }) async {
    // add it to the decoder config
    String filePath = "lib/routes/$routerName.dart";
    String originalFile = await loadAsset(filePath);

    // create new file
    String fileCreated = createTemplate(originalFile);
    if (fileCreated == "") {
      return;
    }

    // Add import
    fileCreated = "$classImport\n$fileCreated";

    // save new file
    final File file = File(filePath);
    RegExp regEx = RegExp(r'^([\s]+)?}\);([\n\s\S]+)?$');

    await file.writeAsString(fileCreated.replaceAll(regEx, '});'));
  }

  /// Load an asset from the project using an [assetPath].
  static Future<String> loadAsset(String assetPath) async {
    File file = File(assetPath);
    if ((await file.exists()) == false) {
      return "";
    }
    return await file.readAsString();
  }

  /// Checks if the help flag is set.
  static void hasHelpFlag(bool hasHelpFlag, String usage) {
    if (hasHelpFlag) {
      MetroConsole.writeInBlack(usage);
      exit(0);
    }
  }

  /// Checks that a command has [arguments].
  static void checkArguments(List<String> arguments, String usage) {
    if (arguments.isEmpty) {
      MetroConsole.writeInBlack(usage);
      exit(1);
    }
  }

  /// Creates a new Slate using [templates].
  static Future<void> createSlate(
    List<NyTemplate> templates, {
    bool? hasForceFlag,
  }) async {
    String pubspecYaml = await MetroService.loadAsset('pubspec.yaml');
    for (var template in templates) {
      for (String pluginRequired in template.pluginsRequired) {
        if ((!pubspecYaml.contains(pluginRequired))) {
          MetroConsole.writeInRed(
            "Your project is missing the $pluginRequired package in your pubspec.yaml file.",
          );
          MetroConsole.writeInGreen("Run 'flutter pub add $pluginRequired'");
          exit(1);
        }
      }
    }

    for (var template in templates) {
      String templateName = template.name;
      switch (template.saveTo) {
        case controllersFolder:
          {
            if (templateName.contains("_controller")) {
              templateName = templateName.replaceAll("_controller", "");
            }
            await makeController(
              templateName,
              template.stub,
              forceCreate: (hasForceFlag ?? false),
            );
            break;
          }
        case widgetsFolder:
          {
            await makeStatelessWidget(
              templateName,
              template.stub,
              forceCreate: (hasForceFlag ?? false),
            );
            break;
          }
        case pagesFolder:
          {
            bool isAuthPage = false;
            if (template.options.containsKey('is_auth_page')) {
              isAuthPage = template.options['is_auth_page'];
            }
            bool isInitialPage = false;
            if (template.options.containsKey('is_initial_page')) {
              isInitialPage = template.options['is_initial_page'];
            }
            if (templateName.contains("_page")) {
              templateName = templateName.replaceAll("_page", "");
            }
            await makePage(
              templateName,
              template.stub,
              forceCreate: (hasForceFlag ?? false),
              addToRoute: true,
              isAuthPage: isAuthPage,
              isInitialPage: isInitialPage,
            );
            break;
          }
        case modelsFolder:
          {
            await makeModel(
              templateName,
              template.stub,
              forceCreate: (hasForceFlag ?? false),
              addToConfig: true,
            );
            break;
          }
        case providerFolder:
          {
            if (templateName.contains("_provider")) {
              templateName = templateName.replaceAll("_provider", "");
            }
            await makeProvider(
              templateName,
              template.stub,
              forceCreate: (hasForceFlag ?? false),
              addToConfig: true,
            );
            break;
          }
        case eventsFolder:
          {
            if (templateName.contains("_event")) {
              templateName = templateName.replaceAll("_event", "");
            }
            await makeEvent(
              templateName,
              template.stub,
              forceCreate: (hasForceFlag ?? false),
              addToConfig: true,
            );
            break;
          }
        case networkingFolder:
          {
            if (templateName.contains("_api_service")) {
              templateName = templateName.replaceAll("_api_service", "");
            }
            await makeApiService(
              templateName,
              template.stub,
              forceCreate: (hasForceFlag ?? false),
              addToConfig: true,
            );
            break;
          }
        case formsFolder:
          {
            if (templateName.contains("_form")) {
              templateName = templateName.replaceAll("_form", "");
            }
            await makeForm(
              templateName,
              template.stub,
              forceCreate: (hasForceFlag ?? false),
            );
            break;
          }
        case commandsFolder:
          {
            if (templateName.contains("_command")) {
              templateName = templateName.replaceAll("_command", "");
            }
            String category = 'app';
            if (template.options.containsKey('category')) {
              category = template.options['category'];
            }
            await makeCommand(
              templateName,
              template.stub,
              forceCreate: (hasForceFlag ?? false),
              category: category,
            );
            break;
          }
        default:
          {
            continue;
          }
      }
    }
  }

  /// Builds sorted, de-duplicated [NyCommand]s from command configs. Scripts are
  /// relative to [scriptDirectory]; [package] commands run in [workingDirectory].
  static Future<List<NyCommand>> discoverCommands(
    List<dynamic> commandConfigs, {
    String scriptDirectory = commandsFolder,
    String? package,
    String defaultCategory = 'app',
    String? workingDirectory,
  }) async {
    // Remove any duplicate commands (same category and name) from commandConfigs
    final Set<String> commandNames = {};
    commandConfigs.removeWhere((config) {
      final key = '${config['category'] ?? defaultCategory}:${config['name']}';
      if (commandNames.contains(key)) {
        return true; // Remove duplicate
      } else {
        commandNames.add(key);
        return false; // Keep unique
      }
    });

    final String source = package == null
        ? 'commands.json'
        : packageCommandsManifest;

    // List of commands
    List<NyCommand> allCommands = commandConfigs.map<NyCommand>((config) {
      assert(config['name'] != null, 'Command "name" is required in $source');
      assert(
        config['script'] != null,
        'Command "script" is required in $source',
      );
      return NyCommand(
        name: config['name'],
        category: config['category'] ?? defaultCategory,
        package: package,
        description: config['description'] is String
            ? config['description']
            : null,
        action: (args) => package == null
            ? _executeCommandScript(
                config['script'],
                args,
                scriptDirectory: scriptDirectory,
              )
            : _executePackageCommand(
                package,
                config['script'],
                args,
                binDirectory: scriptDirectory,
                workingDirectory: workingDirectory,
              ),
      );
    }).toList();

    // Sort commands by category
    allCommands.sort((a, b) {
      if (a.category == b.category) {
        return (a.name ?? "").compareTo(b.name ?? "");
      }
      return (a.category ?? "").compareTo(b.category ?? "");
    });

    return allCommands;
  }

  /// Discovers the project's `commands.json` commands plus package commands (see
  /// [discoverPackageCommands]). Precedence: [reservedCommands], project, packages.
  static Future<List<NyCommand>> discoverCustomCommands({
    Directory? projectDirectory,
    Iterable<String> reservedCommands = const [],
    void Function(String message)? onWarning,
  }) async {
    final void Function(String message) warn =
        onWarning ?? MetroConsole.writeInYellow;

    final List<NyCommand> projectCommands = await _discoverProjectCommands(
      projectDirectory,
    );
    final List<NyCommand> packageCommands = await discoverPackageCommands(
      projectDirectory: projectDirectory,
      onWarning: warn,
    );

    return mergeCommands(
      projectCommands: projectCommands,
      packageCommands: packageCommands,
      reservedCommands: reservedCommands,
      onWarning: warn,
    );
  }

  /// Discovers the commands registered in the project's
  /// `lib/app/commands/commands.json`.
  static Future<List<NyCommand>> _discoverProjectCommands(
    Directory? projectDirectory,
  ) async {
    final Directory commandsDirectory = projectDirectory == null
        ? Directory(commandsFolder)
        : Directory.fromUri(
            projectDirectory.absolute.uri.resolve('$commandsFolder/'),
          );

    try {
      final File configFile = File.fromUri(
        commandsDirectory.absolute.uri.resolve('commands.json'),
      );
      if (await configFile.exists()) {
        final String jsonStr = await configFile.readAsString();
        final List<dynamic> commandConfigs = jsonDecode(jsonStr);
        return await discoverCommands(
          commandConfigs,
          scriptDirectory: commandsDirectory.path,
        );
      }
    } catch (e) {
      MetroConsole.writeInRed(
        'Error loading custom commands: $e\n\nMake sure to create a commands.json file in the lib/app/commands directory.',
      );
    }
    return [];
  }

  /// Discovers commands from packages in `.dart_tool/package_config.json` that ship
  /// a `metro_commands.json` (like commands.json; scripts must live in `bin/`).
  static Future<List<NyCommand>> discoverPackageCommands({
    Directory? projectDirectory,
    void Function(String message)? onWarning,
  }) async {
    final void Function(String message) warn =
        onWarning ?? MetroConsole.writeInYellow;

    final Directory project = (projectDirectory ?? Directory.current).absolute;
    final Uri projectUri = project.uri;
    final File packageConfig = File.fromUri(
      projectUri.resolve(packageConfigPath),
    );
    if (!await packageConfig.exists()) return [];

    List<dynamic> packages;
    try {
      final dynamic decoded = jsonDecode(await packageConfig.readAsString());
      packages = (decoded is Map && decoded['packages'] is List)
          ? decoded['packages']
          : const [];
    } catch (e) {
      warn('[Metro] Could not read $packageConfigPath: $e');
      return [];
    }

    final List<NyCommand> commands = [];
    for (final dynamic package in packages) {
      if (package is! Map) continue;
      final dynamic name = package['name'];
      final dynamic rootUri = package['rootUri'];
      if (name is! String || rootUri is! String) continue;

      // rootUri is relative to the package_config.json file itself and may be
      // percent-encoded, so resolve it as a URI rather than joining strings.
      Uri packageRoot;
      try {
        packageRoot = packageConfig.uri.resolveUri(Uri.parse(rootUri));
      } on FormatException {
        continue;
      }
      if (!packageRoot.path.endsWith('/')) {
        packageRoot = packageRoot.replace(path: '${packageRoot.path}/');
      }

      // Skip the project itself - it registers its commands in commands.json.
      if (packageRoot == projectUri) continue;

      final File manifest = File.fromUri(
        packageRoot.resolve(packageCommandsManifest),
      );
      if (!await manifest.exists()) continue;

      try {
        final dynamic decoded = jsonDecode(await manifest.readAsString());
        if (decoded is! List) {
          throw const FormatException('Expected a JSON array of commands');
        }

        final List<dynamic> configs = [];
        for (final Object? config in decoded) {
          if (config is! Map ||
              config['name'] is! String ||
              config['script'] is! String) {
            warn(
              '[Metro] Ignoring an invalid command in $packageCommandsManifest of package "$name" - "name" and "script" are required',
            );
            continue;
          }
          if (!_isBinScriptName(config['script'])) {
            warn(
              '[Metro] Ignoring "${config['category'] ?? name}:${config['name']}" in $packageCommandsManifest of package "$name" - "script" must name a Dart file directly inside the package\'s bin/ folder, e.g. "my_command.dart"',
            );
            continue;
          }
          configs.add(config);
        }

        commands.addAll(
          await discoverCommands(
            configs,
            scriptDirectory: packageRoot.resolve('bin/').toFilePath(),
            package: name,
            defaultCategory: name,
            workingDirectory: project.path,
          ),
        );
      } catch (e) {
        warn(
          '[Metro] Could not load $packageCommandsManifest from package "$name": $e',
        );
      }
    }

    commands.sort((a, b) {
      final int byPackage = (a.package ?? '').compareTo(b.package ?? '');
      if (byPackage != 0) return byPackage;
      return a.fullName.compareTo(b.fullName);
    });

    return commands;
  }

  /// Whether [script] names a Dart file directly inside a `bin/` folder, the
  /// only place `dart run <package>:<executable>` can run a file from.
  static bool _isBinScriptName(String script) =>
      script.endsWith('.dart') &&
      script.length > '.dart'.length &&
      !script.contains('/') &&
      !script.contains('\\');

  /// Merges project and package commands. Precedence: [reservedCommands] (built-ins),
  /// then project, then packages; a shadowed command is dropped with an [onWarning].
  static List<NyCommand> mergeCommands({
    required List<NyCommand> projectCommands,
    required List<NyCommand> packageCommands,
    Iterable<String> reservedCommands = const [],
    void Function(String message)? onWarning,
  }) {
    final void Function(String message) warn =
        onWarning ?? MetroConsole.writeInYellow;
    final Set<String> reserved = reservedCommands.toSet();
    final Map<String, NyCommand> taken = {};
    final List<NyCommand> merged = [];

    for (final NyCommand command in projectCommands) {
      final String key = command.fullName;
      if (reserved.contains(key)) {
        warn(
          '[Metro] Skipping "$key" from $commandsFolder/commands.json - it is a built-in Metro command',
        );
        continue;
      }
      if (taken.containsKey(key)) continue;
      taken[key] = command;
      merged.add(command);
    }

    for (final NyCommand command in packageCommands) {
      final String key = command.fullName;
      if (reserved.contains(key)) {
        warn(
          '[Metro] Skipping "$key" from package "${command.package}" - it is a built-in Metro command',
        );
        continue;
      }
      final NyCommand? existing = taken[key];
      if (existing != null) {
        final String owner = existing.package == null
            ? 'your project'
            : 'package "${existing.package}"';
        warn(
          '[Metro] Skipping "$key" from package "${command.package}" - it is already defined by $owner',
        );
        continue;
      }
      taken[key] = command;
      merged.add(command);
    }

    return merged;
  }

  /// Renders the menu section: project commands under `[Custom Commands]`, each
  /// package under `[<package> Commands]`, descriptions aligned. Empty if none.
  static String customCommandsMenu(List<NyCommand> commands) {
    if (commands.isEmpty) return '';

    final List<NyCommand> projectCommands = commands
        .where((command) => command.package == null)
        .toList();
    final Map<String, List<NyCommand>> packageCommands = {};
    for (final NyCommand command in commands) {
      if (command.package == null) continue;
      packageCommands.putIfAbsent(command.package!, () => []).add(command);
    }

    final StringBuffer buffer = StringBuffer();
    void writeSection(String title, List<NyCommand> items) {
      if (buffer.isNotEmpty) buffer.writeln();
      buffer.writeln('[$title]');
      int width = 0;
      for (final NyCommand item in items) {
        if (item.fullName.length > width) width = item.fullName.length;
      }
      for (final NyCommand item in items) {
        buffer.write('  ${item.fullName}');
        final String? description = item.description;
        if (description != null && description.isNotEmpty) {
          buffer.write(' ' * (width - item.fullName.length + 4));
          buffer.write(description);
        }
        buffer.writeln();
      }
    }

    if (projectCommands.isNotEmpty) {
      writeSection('Custom Commands', projectCommands);
    }
    for (final MapEntry<String, List<NyCommand>> entry
        in packageCommands.entries) {
      writeSection('${entry.key} Commands', entry.value);
    }

    return buffer.toString();
  }

  /// Runs a project command script (`dart run <file>`, [scriptPath] relative to
  /// [scriptDirectory]) and returns its exit code.
  static Future<int> _executeCommandScript(
    String scriptPath,
    List<String> args, {
    String scriptDirectory = commandsFolder,
  }) async {
    final File script = File.fromUri(
      Directory(scriptDirectory).absolute.uri.resolve(scriptPath),
    );
    if (!await script.exists()) {
      MetroConsole.writeInRed('Command script not found: ${script.path}');
      return 1;
    }
    return await runProcessWithArguments('dart', ['run', script.path, ...args]);
  }

  /// Runs a package `bin/` command as `dart run <package>:<executable>` in the project,
  /// so imports resolve through the project, not the package. Returns the exit code.
  static Future<int> _executePackageCommand(
    String package,
    String script,
    List<String> args, {
    required String binDirectory,
    String? workingDirectory,
  }) async {
    final File file = File.fromUri(
      Directory(binDirectory).absolute.uri.resolve(script),
    );
    if (!await file.exists()) {
      MetroConsole.writeInRed('Command script not found: ${file.path}');
      return 1;
    }
    final String executable = script.substring(
      0,
      script.length - '.dart'.length,
    );
    return await runProcessWithArguments('dart', [
      'run',
      '$package:$executable',
      ...args,
    ], workingDirectory: workingDirectory);
  }

  /// Adds [entries] to the end of the `modelDecoders` map in [file].
  ///
  /// The map's closing brace is found by counting braces, so entries that
  /// contain their own `{ }`, such as a `OneOf.byKey` map, don't cut the
  /// map short. Returns null when the map can't be found.
  static String? addToModelDecoders(String file, String entries) {
    const String declaration = 'final Map<Type, dynamic> modelDecoders = {';
    int start = file.indexOf(declaration);
    if (start == -1) return null;

    int open = start + declaration.length - 1;
    int? close = _closingBrace(file, open);
    if (close == null) return null;

    return file.replaceRange(close, close, '\n$entries');
  }

  /// Matches `modelDecoders = decoders([`, the list form of decoders.dart.
  static final RegExp _decodersList = RegExp(
    r'modelDecoders\s*=\s*decoders\(\s*\[',
  );

  /// Whether [file] declares `modelDecoders` with `decoders([...])`.
  static bool usesDecodersList(String file) => _decodersList.hasMatch(file);

  /// Adds [entries] to the end of the `decoders([...])` list in [file].
  ///
  /// Returns null when the list can't be found.
  static String? addToDecodersList(String file, String entries) {
    RegExpMatch? match = _decodersList.firstMatch(file);
    if (match == null) return null;

    int open = match.end - 1;
    int? close = _closingBrace(file, open, openChar: '[', closeChar: ']');
    if (close == null) return null;

    List<String> lines = file
        .substring(open + 1, close)
        .trimRight()
        .split('\n');
    // The last line of code, skipping comments, decides whether a comma is
    // needed. It goes straight after that code, or on its own line when the
    // code ends in a comment it would land inside.
    int lastCode = lines.lastIndexWhere((line) {
      String code = line.trim();
      return code.isNotEmpty && !code.startsWith('//');
    });
    if (lastCode != -1) {
      String code = lines[lastCode].trimRight();
      if (code.contains('//')) {
        if (!code.endsWith(',')) lines.add(',');
      } else if (!code.endsWith(',')) {
        lines[lastCode] = '$code,';
      }
    }
    return file.replaceRange(open + 1, close, '${lines.join('\n')}\n$entries');
  }

  /// The index of the `}` that closes the `{` at [open] in [source], or null.
  /// Pass [openChar] and [closeChar] to match other brackets, such as `[`.
  ///
  /// Brackets inside strings and `//` comments are ignored.
  static int? _closingBrace(
    String source,
    int open, {
    String openChar = '{',
    String closeChar = '}',
  }) {
    int depth = 0;
    for (int i = open; i < source.length; i++) {
      String char = source[i];
      if (char == '/' && source.startsWith('//', i)) {
        int end = source.indexOf('\n', i);
        if (end == -1) return null;
        i = end;
      } else if (char == "'" || char == '"') {
        int j = i + 1;
        while (j < source.length && source[j] != char) {
          if (source[j] == '\\') j++;
          j++;
        }
        i = j;
      } else if (char == openChar) {
        depth++;
      } else if (char == closeChar) {
        depth--;
        if (depth == 0) return i;
      }
    }
    return null;
  }

  /// Safely gets the first capture group from regex matches.
  /// Returns null if no matches found.
  static String? _getFirstRegexMatch(RegExp regex, String content) {
    final List<RegExpMatch> matches = regex.allMatches(content).toList();
    if (matches.isEmpty) return null;
    return matches.first.group(1);
  }
}

/// IterableExtension
extension IterableExtension<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (var element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}

/// Creates a new file from a [path] and [value].
Future<void> _createNewFile(
  String path,
  String value, {
  Function()? onSuccess,
}) async {
  final File file = File(path);
  File fileCreated = await file.writeAsString(value);
  if (await fileCreated.exists()) {
    if (onSuccess == null) return;
    onSuccess();
  }
}

/// Creates a new directory from a [path] if it doesn't exist.
Future<void> _makeDirectory(String path) async {
  Directory directory = Directory(path);
  if (!(await directory.exists())) {
    await directory.create(recursive: true);
  }
}

/// Checks if a file exists from a [path].
/// Use [shouldForceCreate] to override check.
Future<void> _checkIfFileExists(
  String path, {
  bool shouldForceCreate = false,
}) async {
  if (await File(path).exists() && shouldForceCreate == false) {
    MetroConsole.writeInRed('$path already exists');
    exit(1);
  }
}

/// Capitalize a String value.
/// Accepts an [input] and returns a [String].
String capitalize(String input) {
  if (input.isEmpty) {
    return input;
  }
  return input[0].toUpperCase() + input.substring(1);
}
