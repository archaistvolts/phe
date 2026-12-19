from setuptools import setup, Extension
from Cython.Build import cythonize

setup(
    ext_modules=cythonize(
        Extension(
            "pokerev",
            ["pokerev.pyx"],
            include_dirs=["../src"],
            library_dirs=["../zig-out/lib"],
            libraries=["pokerev"],
            runtime_library_dirs=["$ORIGIN"],
        )
    )
)
