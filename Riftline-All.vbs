' Starts Riftline with every game (Apex, Overwatch 2 and the others),
' even on a PC where the Apex edition is the default (edition.txt).
Set shell = CreateObject("WScript.Shell")
folder = CreateObject("Scripting.FileSystemObject").GetParentFolderName(WScript.ScriptFullName)
If Not CreateObject("Scripting.FileSystemObject").FileExists(folder & "\Riftline.exe") Then
  MsgBox "Riftline.exe is missing. Extract the whole Riftline folder first.", vbExclamation, "Riftline"
  WScript.Quit 1
End If
shell.Environment("Process")("RIFTLINE_EDITION") = "all"
shell.CurrentDirectory = folder
shell.Run """" & folder & "\Riftline.exe""", 1, False
