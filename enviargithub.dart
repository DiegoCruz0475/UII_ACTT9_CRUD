import 'dart:io';

void main() async {
  print('====================================================');
  print('🤖 ASISTENTE PARA SUBIR TU PROYECTO A GITHUB 🤖');
  print('====================================================\n');

  // 1. Preguntar por el link del repositorio
  stdout.write('1. Ingresa el enlace (URL) de tu repositorio en GitHub \n(ej. https://github.com/usuario/mi_proyecto.git): ');
  String? repoUrl = stdin.readLineSync();
  
  if (repoUrl == null || repoUrl.trim().isEmpty) {
    print('\n❌ Error: El enlace del repositorio no puede estar vacío.');
    return;
  }

  // 2. Preguntar por el mensaje del commit
  stdout.write('\n2. Ingresa el mensaje para tu commit \n(ej. "Mi primer commit" o qué cambios hiciste): ');
  String? commitMessage = stdin.readLineSync();
  
  if (commitMessage == null || commitMessage.trim().isEmpty) {
    commitMessage = 'Primer commit'; // Mensaje por defecto
    print('⚠️ Mensaje vacío. Se usará el mensaje por defecto: "$commitMessage"');
  }

  // 3. Establecer rama main por defecto o pedir nombre
  stdout.write('\n3. Ingresa el nombre de la rama \n(Presiona Enter para usar "main" por defecto): ');
  String? branchName = stdin.readLineSync();
  
  if (branchName == null || branchName.trim().isEmpty) {
    branchName = 'main';
  }

  // Confirmación
  print('\n----------------------------------------------------');
  print('📋 RESUMEN DE DATOS:');
  print('   Repositorio : $repoUrl');
  print('   Commit      : $commitMessage');
  print('   Rama        : $branchName');
  print('----------------------------------------------------');
  
  stdout.write('\n¿Los datos son correctos? ¿Deseas proceder con la subida? (s/n): ');
  String? confirm = stdin.readLineSync();
  if (confirm?.toLowerCase() != 's') {
    print('\n🛑 Operación cancelada por el usuario. No se hicieron cambios.');
    return;
  }

  print('\n🚀 Ejecutando comandos de Git, por favor espera...\n');

  // Modificamos la función auxiliar para retornar el resultado en vez de cerrarse automáticamente
  Future<ProcessResult> runCommand(String command, List<String> args) async {
    print('>> Ejecutando: $command ${args.join(' ')}');
    var result = await Process.run(command, args, runInShell: true);
    
    if (result.stdout.toString().trim().isNotEmpty) {
      print(result.stdout);
    }
    if (result.stderr.toString().trim().isNotEmpty) {
      print(result.stderr);
    }
    return result;
  }

  // Metodo para limpiar sesión guardada ocultamente
  Future<void> limpiarCredenciales() async {
    print('🧹 Limpiando los datos de la cuenta de GitHub anterior almacenados en tu PC...');
    try {
      // Usar Git nativo para rechazar la credencial guardada
      var process = await Process.start('git', ['credential', 'reject']);
      process.stdin.writeln('protocol=https');
      process.stdin.writeln('host=github.com');
      await process.stdin.close();
      await process.exitCode;
      
      // Asegurarnos en Windows matando llaves típicas de credenciales de Git
      await Process.run('cmdkey', ['/delete:LegacyGeneric:target=git:https://github.com'], runInShell: true);
      await Process.run('cmdkey', ['/delete:git:https://github.com'], runInShell: true);
    } catch (e) {
      // Falla silenciosa
    }
  }

  // Secuencia de comandos Git
  var initRes = await runCommand('git', ['init']);
  if (initRes.exitCode != 0) { print('❌ Falló al inicializar Git.'); exit(initRes.exitCode); }
  
  var addRes = await runCommand('git', ['add', '.']);
  if (addRes.exitCode != 0) { print('❌ Falló al agregar archivos.'); exit(addRes.exitCode); }
  
  await runCommand('git', ['commit', '-m', commitMessage]); 
  
  var branchRes = await runCommand('git', ['branch', '-M', branchName]);
  if (branchRes.exitCode != 0) { print('❌ Falló al cambiar la rama.'); exit(branchRes.exitCode); }
  
  var remoteResult = await Process.run('git', ['remote'], runInShell: true);
  if (remoteResult.stdout.toString().contains('origin')) {
    await runCommand('git', ['remote', 'set-url', 'origin', repoUrl.trim()]);
  } else {
    await runCommand('git', ['remote', 'add', 'origin', repoUrl.trim()]);
  }

  // Intentamos Hacer Push original
  var pushRes = await runCommand('git', ['push', '-u', 'origin', branchName]);
  
  // SI EL PUSH FALLA, interceptamos el error
  if (pushRes.exitCode != 0) {
    String errorLog = pushRes.stderr.toString();
    
    // Verificamos si es Error 403 (Permisos / Cuenta incorrecta en PC compartida)
    if (errorLog.contains('403') || errorLog.contains('Permission')) {
      print('\n====================================================');
      print('⚠️ ERROR DE PERMISOS DETECTADO (Error 403) ⚠️');
      print('La computadora está intentando usar una cuenta de GitHub diferente.');
      print('====================================================\n');
      
      // Automáticamente limpiamos sin sacar de la experiencia
      await limpiarCredenciales();
      
      print('\n🔄 Reintentando la subida para forzar un nuevo inicio de sesión...');
      print('❗️ PRESTA ATENCIÓN: Se te pedirá ingresar nuevamente al navegador. ¡USA TU PROPIA CUENTA!');
      
      // Reintentamos el push
      var pushRetry = await runCommand('git', ['push', '-u', 'origin', branchName]);
      
      if (pushRetry.exitCode != 0) {
        print('\n❌ El segundo intento falló. Código de error: ${pushRetry.exitCode}');
        exit(pushRetry.exitCode);
      }
    } else {
      print('\n❌ El comando de subida falló. Código: ${pushRes.exitCode}');
      exit(pushRes.exitCode); // Salir si es un error distinto a permisos
    }
  }

  print('\n====================================================');
  print(' ✅ ¡PROCESO COMPLETADO EXITOSAMENTE! ✅ ');
  print(' Tu proyecto ya debería estar subido a GitHub.');
  print('====================================================\n');
}
