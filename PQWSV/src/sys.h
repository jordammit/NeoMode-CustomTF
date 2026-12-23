/*
Copyright (C) 1996-1997 Id Software, Inc.

This program is free software; you can redistribute it and/or
modify it under the terms of the GNU General Public License
as published by the Free Software Foundation; either version 2
of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

See the GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program; if not, write to the Free Software
Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA  02111-1307, USA.


*/
// sys.h -- non-portable functions


//
// file IO
//

#ifndef __SYS_H__
#define __SYS_H__

#define DEFAULT_MEM_SIZE	(32 * 1024 * 1024) // 32 Mb

// returns the file size
// return -1 if file is not present
// the file should be in BINARY mode for stupid OSs that care
#define MAX_DIRFILES 4096
#define MAX_DEMO_NAME 196

typedef struct
{
	char	name[MAX_DEMO_NAME];
	int	size;
	int	time;
	qbool	isdir; //bliP: list dir
} file_t;

typedef struct
{
	file_t *files;
	int	size;
	int	numfiles;
	int	numdirs;
} dir_t;

int		Sys_FileTime (const char *path);
void	Sys_mkdir (const char *path);
int		Sys_rmdir (const char *path);
int		Sys_remove (const char *path);
dir_t	Sys_listdir (const char *path, const char *ext, int sort_type);
int		Sys_EnumerateFiles (char *gpath, char *match, int (*func)(char *, int, void *), void *parm);
int		Sys_compare_by_date (const void *a, const void *b);
int		Sys_compare_by_name (const void *a, const void *b);
#define SORT_NO			0
#define SORT_BY_DATE	1
#define SORT_BY_NAME	2

//
// system IO
//
void Sys_Error (const char *error, ...); // an error will cause the entire program to exit

void Sys_Printf (char *fmt, ...); // send text to the console

void Sys_ConsoleColor(int forecolor, int backcolor); // OfN
void Sys_BeginColor(void);
void Sys_EndColor(void);

// OfN - Color values
// STAL: brackets added, so the values work inside expressions
#define COLOR_BLACK    0x00
#ifdef _WIN32 // Windows oriented values (Win32 API friendly)
	#define COLOR_RED      0x04
	#define COLOR_GREEN    0x02
	#define COLOR_BLUE     0x01
#else // Unix oriented values (ANSI friendly)
	#define COLOR_RED      0x01
	#define COLOR_GREEN    0x02
	#define COLOR_BLUE     0x04
#endif 
#define COLOR_BROWN    (COLOR_RED | COLOR_GREEN)
#define COLOR_ORANGE   COLOR_BROWN
#define COLOR_MAGENTA  (COLOR_BLUE | COLOR_RED)
#define COLOR_CYAN     (COLOR_GREEN | COLOR_BLUE)
#define COLOR_GRAY     (COLOR_RED | COLOR_GREEN | COLOR_BLUE)
#define COLOR_INTENSE  0x08
#define COLOR_PINK     (COLOR_MAGENTA | COLOR_INTENSE)
#define COLOR_YELLOW   (COLOR_BROWN | COLOR_INTENSE)
#define COLOR_TEAL     (COLOR_CYAN | COLOR_INTENSE)
#define COLOR_LRED     (COLOR_RED | COLOR_INTENSE)
#define COLOR_LGREEN   (COLOR_GREEN | COLOR_INTENSE)
#define COLOR_LBLUE    (COLOR_BLUE | COLOR_INTENSE)
#define COLOR_WHITE    (COLOR_GRAY | COLOR_INTENSE)

#define COLOR_DEFAULT  -1
#define COLOR_CURRENT  -2
#define COLOR_NOCHANGE COLOR_CURRENT
#define COLOR_RESET    COLOR_DEFAULT

// Custom color states
#define CCSTATE_NORMAL 0
#define CCSTATE_CUSTOM 1
#define CCSTATE_BEBACK 2

// Color Settings

//- Connection messages 
#define COLOR_FORE_CONNECTION COLOR_GREEN
#define COLOR_BACK_CONNECTION COLOR_DEFAULT
//- Drop messages
#define COLOR_FORE_DROP COLOR_RED
#define COLOR_BACK_DROP COLOR_DEFAULT
//- Command Prompt
#define COLOR_FORE_PROMPT COLOR_WHITE
#define COLOR_BACK_PROMPT COLOR_DEFAULT
//- Input Command
#define COLOR_FORE_COMMANDLINE COLOR_TEAL
#define COLOR_BACK_COMMANDLINE COLOR_DEFAULT
//- Chat text
#define COLOR_FORE_CHAT COLOR_WHITE
#define COLOR_BACK_CHAT COLOR_DEFAULT
//- Admin (Rcon's)
#define COLOR_FORE_ADMIN COLOR_CYAN
#define COLOR_BACK_ADMIN COLOR_DEFAULT
//- Console say's
#define COLOR_FORE_CONSAY COLOR_BROWN
#define COLOR_BACK_CONSAY COLOR_DEFAULT
//- STAL: Quake's red text and gold numbers
#define COLOR_FORE_REDTEXT COLOR_LRED
#define COLOR_FORE_GOLDTEXT COLOR_YELLOW

extern int CustomColor_state;
extern int CurrentForeColor, CurrentBackColor; // STAL: for Q_printcolortext
extern cvar_t con_color; // STAL: for the startup line
// OfN - End

void Sys_Quit (qbool restart);

double Sys_DoubleTime (void);

char *Sys_ConsoleInput (void);

//void Sys_Sleep (void);
// called to yield for a little bit so as
// not to hog cpu when paused or debugging

void Sys_Init (void);

void Sys_Sleep (unsigned long ms);

int Sys_Script (const char *path, const char *args);

#ifdef _WIN32

#include <conio.h>
#include <direct.h>		// _mkdir
#include <process.h>
#include <winsock2.h>
#include <windows.h>
#include "resource.h"
#include "sv_windows.h"
typedef HMODULE DL_t;
#define DLEXT "dll"

#else

#include <signal.h>
#include <dlfcn.h>
#include <unistd.h>
#include <fcntl.h>
#include <pwd.h>
#include <grp.h>

#include <stdint.h> /* for intptr_t */

#if defined(__linux__) || defined(__FreeBSD__) || defined(__OpenBSD__) || defined(__NetBSD__) || defined(__DragonFly__) || defined(__sun__) || defined(__GNUC__) || defined(__APPLE__)
#include <sys/time.h>
#include <dirent.h>
#if (defined(__FreeBSD__) || defined(__OpenBSD__)  || defined(__NetBSD__) || defined(__DragonFly__)) && defined(KQUEUE)
#include <sys/types.h>
#include <sys/event.h>
#ifdef __OpenBSD__ // OpenBSD tell me it want it for kqueue
#include <sys/time.h>
#endif /* !__OpenBSD__ */
#endif
#else
#include <sys/dir.h>
#endif

#ifndef _PATH_DEVNULL
#define _PATH_DEVNULL "/dev/null"
#else
#include <paths.h>
#endif // __sun__ have no _PATH_DEVNULL

typedef void *DL_t;
#ifdef __APPLE__
#define DLEXT "dylib"
#else
#define DLEXT "so"
#endif

#endif /* _WIN32 */

DL_t Sys_DLOpen (const char *path);
qbool Sys_DLClose( DL_t dl);
void *Sys_DLProc (DL_t dl, const char *name);

#ifndef _WIN32
#define DWORD unsigned int
#define WINAPI
#include <pthread.h>
#endif

int  Sys_CreateThread(DWORD (WINAPI *func)(void *), void *param);

#endif /* !__SYS_H__ */
