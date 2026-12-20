:: The r_clang wrapper drops R's generated tmp.def export list, so export the
:: package init function explicitly (as r-sf and r-vapour do).
sed -i -e "s/void R_init_terra/__declspec(dllexport) void R_init_terra/" src/RcppExports.cpp
IF %ERRORLEVEL% NEQ 0 exit /B 1

"%R%" CMD INSTALL --build . %R_ARGS%
IF %ERRORLEVEL% NEQ 0 exit /B 1
