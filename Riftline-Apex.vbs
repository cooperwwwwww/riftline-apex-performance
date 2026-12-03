' Starts Riftline as the Apex edition: Apex Legends only, no other games.
' Riftline.exe and its engine read RIFTLINE_EDITION from this process.
Set shell = CreateObject("WScript.Shell")
folder = CreateObject("Scripting.FileSystemObject").GetParentFolderName(WScript.ScriptFullName)
If Not CreateObject("Scripting.FileSystemObject").FileExists(folder & "\Riftline.exe") Then
  MsgBox "Riftline.exe is missing. Extract the whole Riftline folder first.", vbExclamation, "Riftline Apex"
  WScript.Quit 1
End If
shell.Environment("Process")("RIFTLINE_EDITION") = "apex"
shell.CurrentDirectory = folder
shell.Run """" & folder & "\Riftline.exe""", 1, False
