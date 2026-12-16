// Offline compile check for the bridge addon: compiles sbox-bridge-addon/Editor the way the
// s&box editor compiles a project's Editor/ folder (engine Roslyn, C# 15, Sandbox.Generator,
// the editor compiler's reference set), without launching the editor. Built and run by
// compile-check.ps1 on the engine's own .NET runtime.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.Loader;

static class CompileCheck
{
	static string Managed;

	static int Main( string[] args )
	{
		if ( args.Length < 2 ) { Console.Error.WriteLine( "usage: CompileCheck <engineDir> <sourceDir> [extraRefDir]" ); return 2; }
		Managed = Path.Combine( args[0], "bin", "managed" );
		AssemblyLoadContext.Default.Resolving += ( ctx, name ) =>
		{
			var p = Path.Combine( Managed, name.Name + ".dll" );
			return File.Exists( p ) ? ctx.LoadFromAssemblyPath( p ) : null;
		};
		return Run( args[0], args[1], args.Length > 2 ? args[2] : null );
	}

	static int Run( string engine, string src, string extraRefDir )
	{
		var parse = Microsoft.CodeAnalysis.CSharp.CSharpParseOptions.Default
			.WithLanguageVersion( Microsoft.CodeAnalysis.CSharp.LanguageVersion.Preview )
			.WithPreprocessorSymbols( "SANDBOX", "DEBUG" );

		var trees = new List<Microsoft.CodeAnalysis.SyntaxTree>();
		foreach ( var f in Directory.EnumerateFiles( src, "*.cs", SearchOption.AllDirectories ) )
		{
			if ( f.Contains( Path.DirectorySeparatorChar + "obj" + Path.DirectorySeparatorChar ) ) continue;
			trees.Add( Microsoft.CodeAnalysis.CSharp.CSharpSyntaxTree.ParseText( File.ReadAllText( f ), parse, f ) );
		}
		// What Project.UpdateEditorCompiler puts in /.obj/__compiler_extra.cs
		trees.Add( Microsoft.CodeAnalysis.CSharp.CSharpSyntaxTree.ParseText(
			"global using static Sandbox.Internal.GlobalToolsNamespace;\nglobal using static Sandbox.Internal.GlobalGameNamespace;\n",
			parse, "/.obj/__compiler_extra.cs" ) );

		var refs = new List<string>();
		var runtime = Directory.GetDirectories( Path.Combine( engine, "bin", "dotnet", "shared", "Microsoft.NETCore.App" ) ).OrderBy( x => x ).Last();
		refs.AddRange( Directory.GetFiles( runtime, "*.dll" ).Where( IsManaged ) );
		foreach ( var n in new[] { "Sandbox.System", "Sandbox.Engine", "Sandbox.Filesystem", "Sandbox.Reflection", "Sandbox.Mounting",
			"Microsoft.AspNetCore.Components", "Sandbox.AppSystem", "Sandbox.Tools", "Sandbox.Compiling", "Microsoft.CodeAnalysis",
			"Microsoft.CodeAnalysis.CSharp", "Sandbox.Bind", "Facepunch.ActionGraphs", "SkiaSharp", "Sandbox.Rendering", "Sandbox.Navigation", "Sandbox.Layout" } )
		{
			var p = Path.Combine( Managed, n + ".dll" );
			if ( File.Exists( p ) ) refs.Add( p );
		}
		// toolbase + editor packages (actiongraph, shadergraph, moviemaker, hammer, animgraph): the editor
		// caches them in <engine>/.source2/precompile/<name>.<hash>.dll; take the newest of each.
		var pre = extraRefDir ?? Path.Combine( engine, ".source2", "precompile" );
		foreach ( var n in new[] { "toolbase", "actiongraph", "shadergraph", "moviemaker", "hammer", "animgraph" } )
		{
			var hit = Directory.Exists( pre ) ? new DirectoryInfo( pre ).GetFiles( n + ".*.dll" ).OrderByDescending( x => x.LastWriteTimeUtc ).FirstOrDefault() : null;
			if ( hit != null ) refs.Add( hit.FullName );
			else Console.WriteLine( $"warning: no precompiled {n} under {pre} (open the editor once on this engine build)" );
		}

		var opts = new Microsoft.CodeAnalysis.CSharp.CSharpCompilationOptions( Microsoft.CodeAnalysis.OutputKind.DynamicallyLinkedLibrary )
			.WithAllowUnsafe( true )
			.WithNullableContextOptions( Microsoft.CodeAnalysis.NullableContextOptions.Disable )
			.WithSpecificDiagnosticOptions( new Dictionary<string, Microsoft.CodeAnalysis.ReportDiagnostic>
			{
				["CS1701"] = Microsoft.CodeAnalysis.ReportDiagnostic.Suppress,
				["CS1702"] = Microsoft.CodeAnalysis.ReportDiagnostic.Suppress,
				["CS1591"] = Microsoft.CodeAnalysis.ReportDiagnostic.Suppress,
			} );
		var comp = Microsoft.CodeAnalysis.CSharp.CSharpCompilation.Create( "claudebridge.editor", trees,
			refs.Select( r => (Microsoft.CodeAnalysis.MetadataReference)Microsoft.CodeAnalysis.MetadataReference.CreateFromFile( r ) ), opts );

		var proc = new Sandbox.Generator.Processor { AddonName = "claudebridge.editor" };
		foreach ( var t in trees ) proc.AddonFileMap[t.FilePath] = Path.GetRelativePath( src, t.FilePath ).Replace( '\\', '/' );
		proc.Run( comp, trees );
		if ( proc.Exception != null ) Console.WriteLine( "generator exception: " + proc.Exception );
		comp = proc.Compilation ?? comp;

		using var ms = new MemoryStream();
		var emit = comp.Emit( ms );
		var diags = proc.Diagnostics.Concat( emit.Diagnostics )
			.Where( d => d.Severity >= Microsoft.CodeAnalysis.DiagnosticSeverity.Warning ).ToList();
		foreach ( var d in diags.OrderByDescending( d => d.Severity ).ThenBy( d => d.Id ) )
		{
			var span = d.Location.GetLineSpan();
			var file = span.Path is { Length: > 0 } ? Path.GetRelativePath( src, span.Path ) : "";
			Console.WriteLine( $"{d.Severity.ToString().ToLower()} {d.Id} {file}({span.StartLinePosition.Line + 1}): {d.GetMessage()}" );
		}
		int errors = diags.Count( d => d.Severity == Microsoft.CodeAnalysis.DiagnosticSeverity.Error );
		int obsolete = diags.Count( d => d.Id is "CS0618" or "CS0612" );
		Console.WriteLine( $"{trees.Count - 1} files, {refs.Count} refs: {errors} error(s), {diags.Count - errors} warning(s) ({obsolete} obsolete-API)" );
		return emit.Success && errors == 0 ? 0 : 1;
	}

	static bool IsManaged( string path )
	{
		try { System.Reflection.AssemblyName.GetAssemblyName( path ); return true; } catch { return false; }
	}
}
