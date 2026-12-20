:: The r_clang wrapper drops R's generated tmp.def export list, so export the
:: package init function explicitly (as r-sf and r-vapour do).
sed -i -e "s/void R_init_terra/__declspec(dllexport) void R_init_terra/" src/RcppExports.cpp
IF %ERRORLEVEL% NEQ 0 exit /B 1

"%R%" CMD INSTALL --build --no-test-load . %R_ARGS%
IF %ERRORLEVEL% NEQ 0 exit /B 1

:: ---- PROBE ONLY, do not merge -------------------------------------------
:: Hypothesis: terra fails to load because its Rcpp module objects (built
:: with r_clang, MSVC ABI) are walked by Rcpp.dll's Module__* functions,
:: which conda-forge builds with MinGW (GCC ABI, libstdc++).
echo PROBE 1: load terra with the channel's MinGW-built Rcpp
"%R%" -e "library(terra); print(rast(ncols=4, nrows=4))"
echo PROBE 1 exit code %ERRORLEVEL%

echo PROBE 2: load terra with Rcpp rebuilt by r_clang in a private library
sed -i -e "s|^#include <unistd.h>.*|#include <io.h>\n#define open _open\n#define read _read\n#define close _close|" "%SRC_DIR%\rcpp_src\src\date.cpp"
sed -i -e "s|#if ! (defined(__MINGW32__)|#if ! (defined(_WIN32) \|\| defined(__MINGW32__)|" "%SRC_DIR%\rcpp_src\src\date.cpp"
sed -i -e "s/extern \"C\" void R_init_Rcpp/extern \"C\" __declspec(dllexport) void R_init_Rcpp/" "%SRC_DIR%\rcpp_src\src\rcpp_init.cpp"
mkdir "%SRC_DIR%\rcpp_lib"
"%R%" CMD INSTALL --no-test-load -l "%SRC_DIR%\rcpp_lib" "%SRC_DIR%\rcpp_src"
set "R_LIBS=%SRC_DIR%\rcpp_lib"
"%R%" -e "print(find.package('Rcpp')); library(terra); print(rast(ncols=4, nrows=4))"
echo PROBE 2 exit code %ERRORLEVEL%
set "R_LIBS="
