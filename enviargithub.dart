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

  // Función auxiliar para ejecutar componentes en la consola
  Future<void> runCommand(String command, List<String> args) async {
    print('>> Ejecutando: $command ${args.join(' ')}');
    try {
      // Usamos runInShell en true para que encuentre los comandos de sistema
      var result = await Process.run(command, args, runInShell: true);
      
      // Mostrar la salida del comando si hay alguna
      if (result.stdout.toString().trim().isNotEmpty) {
        print(result.stdout);
      }
      
      // Mostrar mensajes de error o advertencias (Git a veces usa stderr para mensajes normales)
      if (result.stderr.toString().trim().isNotEmpty) {
        print(result.stderr);
      }
      
      if (result.exitCode != 0) {
        print('\n❌ El comando falló. Código de error: ${result.exitCode}');
        print('Deteniendo el asistente...');
        exit(result.exitCode);
      }
    } catch (e) {
      print('\n❌ Ocurrió un error al intentar ejecutar "$command": $e');
      print('Asegúrate de tener Git instalado en tu computadora.');
      exit(1);
    }
  }

  // Secuencia de comandos Git
  await runCommand('git', ['init']); // Inicializamos git si no está iniciado
  await runCommand('git', ['add', '.']); // Agregamos todos los archivos
  await runCommand('git', ['commit', '-m', commitMessage]); // Hacemos el commit
  await runCommand('git', ['branch', '-M', branchName]); // Forzamos / establecemos la rama
  
  // Agregar o actualizar el destino remoto (origin)
  var remoteResult = await Process.run('git', ['remote'], runInShell: true);
  if (remoteResult.stdout.toString().contains('origin')) {
    print('ℹ️ El repositorio ya tiene un destino "origin". Se actualizará a la nueva URL...');
    await runCommand('git', ['remote', 'set-url', 'origin', repoUrl.trim()]);
  } else {
    await runCommand('git', ['remote', 'add', 'origin', repoUrl.trim()]);
  }

  // Push al repositorio remoto (GitHub)
  await runCommand('git', ['push', '-u', 'origin', branchName]);

  print('\n====================================================');
  print(' ✅ ¡PROCESO COMPLETADO EXITOSAMENTE! ✅ ');
  print(' Tu proyecto ya debería estar subido a GitHub.');
  print('====================================================\n');
}
