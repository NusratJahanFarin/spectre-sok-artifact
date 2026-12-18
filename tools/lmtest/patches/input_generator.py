"""
File: Input Generation

Copyright (C) Microsoft Corporation
SPDX-License-Identifier: MIT
"""
import ctypes
import random
from typing import List, Tuple

from config import CONF, ConfigException
from test_vectors import TEST_VECTORS
from saved_test import SAVED_TEST
from zero_vectors import ZERO_VECTORS
from interfaces import (
    FixedIn,
    Input,
    InputGenerator,
    LengthOf,
    PublicIn,
    PublicOut,
    Registers,
    SecretAliasOut,
    SecretIn,
    SecretOut,
    SecretOutSameLen,
    StackState,
)
from service import LOGGER

POW32 = pow(2, 32)

def create_input(gen: InputGenerator, *args):
    stack = StackState(gen.stack_addr, gen.stack_size)
    regs = Registers()

    abi = ['rdi', 'rsi', 'rdx', 'rcx', 'r8', 'r9']
    slot = iter(abi)
    matches = []
    for ty, arg in args:
        reg = next(slot)
        if ty == "out":
            setattr(regs, reg, stack.push_null(arg))
        elif ty == "in":
            setattr(regs, reg, stack.push(arg))
        elif ty == "n":
            setattr(regs, reg, arg)
        elif ty == "match":
            matches.append((reg, abi[arg]))
    for dst, src in matches:
        setattr(regs, dst, getattr(regs, src))

    regs.rsp = stack.push_rsp()
    regs.rbp = regs.rsp

    return Input(stack=stack.content, mem_initialized=stack.mem_initialized, regs=regs)

# TODO separate logic of input registers and stack layout vs random input generation

class RandomInputGenerator(InputGenerator):
    def __init__(self, stack_addr, stack_size):
        super().__init__(stack_addr, stack_size)
        seed = CONF.random_input_gen_seed
        if seed is None:
            seed = random.randint(0, POW32)
        random.seed(seed)
        LOGGER.info("input_gen", "seed: " + str(seed))

    def randint(self, min, max):
        return random.randint(min, max)

    def random_bytes(self, n):
        return random.randbytes(n)


# =============================================================
# LightSlh
# =============================================================
class lightslhInputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_1"] + TEST_VECTORS["case_1"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None
# =============================================================
# Cache Transmit
# =============================================================
class CacheTransmit1InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["victim1"] + TEST_VECTORS["victim1"]

    def get_signature(self):
        return {
            "x": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None

class CacheTransmit2InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["victim2"] + TEST_VECTORS["victim2"]

    def get_signature(self):
        return {
            "x": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None

class CacheTransmit3InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["victim3"] + TEST_VECTORS["victim3"]

    def get_signature(self):
        return {
            "x": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None

# =============================================================
# Spectre Case 1
# =============================================================
class SpectreCase1InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_1"] + TEST_VECTORS["case_1"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 2
# =============================================================
class SpectreCase2InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_2"] + TEST_VECTORS["case_2"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 3
# =============================================================
class SpectreCase3InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_3"] + TEST_VECTORS["case_3"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 4
# =============================================================
class SpectreCase4InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_4"] + TEST_VECTORS["case_4"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 5
# =============================================================
class SpectreCase5InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_5"] + TEST_VECTORS["case_5"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 6
# =============================================================
class SpectreCase6InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_6"] + TEST_VECTORS["case_6"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 7
# =============================================================
class SpectreCase7InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_7"] + TEST_VECTORS["case_7"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 8
# =============================================================
class SpectreCase8InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_8"] + TEST_VECTORS["case_8"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 9
# =============================================================
class SpectreCase9InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_9"] + TEST_VECTORS["case_9"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None



# =============================================================
# Spectre Case 9 bis
# =============================================================
class SpectreCase9bisInputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_9_bis"] + TEST_VECTORS["case_9_bis"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None

# =============================================================
# Spectre Case 10
# =============================================================
class SpectreCase10InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_10"] + TEST_VECTORS["case_10"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
 #           "val": PublicIn(1)
        }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 11 (gcc / ker / sub)
# =============================================================
class SpectreCase11InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_11"] + TEST_VECTORS["case_11"]

    def get_signature(self):
        return { "idx": PublicIn(8) }

    def check_result(self, input_, stack_result):
        return None


class SpectreCase11gccInputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_11gcc"] + TEST_VECTORS["case_11gcc"]

    def get_signature(self):
        return { "idx": PublicIn(8) }

    def check_result(self, input_, stack_result):
        return None


class SpectreCase11kerInputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_11ker"] + TEST_VECTORS["case_11ker"]

    def get_signature(self):
        return { "idx": PublicIn(8) }

    def check_result(self, input_, stack_result):
        return None


class SpectreCase11subInputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_11sub"] + TEST_VECTORS["case_11sub"]

    def get_signature(self):
        return { "idx": PublicIn(8) }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 12
# =============================================================
class SpectreCase12InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_12"] + TEST_VECTORS["case_12"]

    def get_signature(self):
        return {
            "x": PublicIn(8)
#            "y": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 13
# =============================================================
class SpectreCase13InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_13"] + TEST_VECTORS["case_13"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None


# =============================================================
# Spectre Case 14
# =============================================================
class SpectreCase14InputGenerator(RandomInputGenerator):
    VECTORS = ZERO_VECTORS["case_14"] + TEST_VECTORS["case_14"]

    def get_signature(self):
        return {
            "idx": PublicIn(8)
        }

    def check_result(self, input_, stack_result):
        return None

# =============================================================
# Tea
# =============================================================          
class TeaInputGenerator(RandomInputGenerator):

    VECTORS = ZERO_VECTORS["encipher"] + TEST_VECTORS["encipher"]


    def get_signature(self):
        return {
            "out": SecretOut(16),   # out[2] → 16 bytes
            "data": PublicIn(16),      # 2 × 8-byte uint64s
            "key": SecretIn(32),       # 4 × 8-byte uint64s
        }

    def check_result(self, input_, stack_result):
        return None

# =============================================================
# Secretbox
# =============================================================  
  
class SecretBoxInputGenerator(RandomInputGenerator):
    KEYBYTES = 32
    NONCEBYTES = 24

    VECTORS = ZERO_VECTORS["secretbox"] + TEST_VECTORS["secretbox"]

    def get_signature(self):
        return {
            "c": SecretOutSameLen("m"),
            "m": SecretIn(4, 256),
            "mlen": LengthOf("m"),
            "n": PublicIn(self.NONCEBYTES),
            "k": SecretIn(self.KEYBYTES),
        }

    def check_result(self, input_: Input, stack_result):
        return None
        
# =============================================================
# Poly1305
# =============================================================     
class Poly1305InputGenerator(RandomInputGenerator):
    KEYBYTES = 32
    BYTES = 16
    VECTORS = ZERO_VECTORS["poly1305"] + TEST_VECTORS["poly1305"]

    def get_signature(self):
        return {
            "mac": SecretOut(self.BYTES),
            "m": SecretIn(4, 256),
            "mlen": LengthOf("m"),
            "k": SecretIn(self.KEYBYTES),
        }

    def check_result(self, input_: Input, stack_result):
        return None
class SalsaInputGenerator(RandomInputGenerator):
    KEYBYTES = 32
    NONCEBYTES = 8
    VECTORS = ZERO_VECTORS["salsa"] + TEST_VECTORS["salsa"]

    def get_signature(self):
        return {
            "c": SecretOutSameLen("m"),
            "m": PublicIn(4, 256),
            "mlen": LengthOf("m"),
            "k": SecretIn(self.KEYBYTES),
            "nonce": PublicIn(self.NONCEBYTES),
        }

    def check_result(self, input_: Input, stack_result):
    	return None
###################################################
# streamxor
###################################################   
class StreamXorInputGenerator(RandomInputGenerator):
    KEYBYTES = 32
    NONCEBYTES = 24

    SECRETBYTES = KEYBYTES

    IN_PLACE = False
    VECTORS = ZERO_VECTORS["streamxor"] + TEST_VECTORS["streamxor"]

    def get_signature(self):
        return {
            "out": SecretAliasOut("message") if self.IN_PLACE else SecretOutSameLen("message"),
            "message": PublicIn(4, 256),
            "len": LengthOf("message"),
            "nonce": PublicIn(self.NONCEBYTES),
            "key": SecretIn(self.KEYBYTES),
        }

    def check_result(self, input_: Input, stack_result: bytes) -> None:
        # get the result from the stack
        result = input_.get_arg("result", stack_result)

        # get the real result
        c = ctypes.CDLL("targets/libsodium.so")
        message = input_.get_arg("message")
        nonce = input_.get_arg("nonce")
        key = input_.get_arg("key")
        out = ctypes.create_string_buffer(len(message))
        c.crypto_stream_xor(out, message, len(message), nonce, key)
        out = bytes(out)

        if result != out:
            LOGGER.emulation_error(out, result)
###################################################
# sha512
###################################################  
class SHA512InputGenerator(RandomInputGenerator):
    BYTES = 64
    VECTORS = ZERO_VECTORS["sha512"] + TEST_VECTORS["sha512"]
    def get_signature(self):
        return {
            "out": SecretOut(self.BYTES),
            "data": SecretIn(4, 256),
            "len": LengthOf("data"),
        }

    def check_result(self, input_: Input, stack_result: bytes) -> None:
        # get the result from the stack
        result = input_.get_arg("result", stack_result)

        # get the real result
        c = ctypes.CDLL("targets/libsodium.so")
        data = input_.get_arg("data")
        out = ctypes.create_string_buffer(self.BYTES)
        c.crypto_hash_sha512(out, data, len(data))
        out = bytes(out)
        if result != out:
            LOGGER.emulation_error(out, result)
###################################################
# ed25519
################################################### 
class Ed25519InputGenerator(RandomInputGenerator):
    # Constants from libsodium
    SECRETKEYBYTES = 64
    BYTES = 64
    SECRETBYTES = SECRETKEYBYTES
    VECTORS = ZERO_VECTORS["ed25519"] + TEST_VECTORS["ed25519"]

    def get_signature(self):
        return {
            "signed_message": SecretOutSameLen("message", add=self.BYTES),
            "signed_message_len": PublicOut(8),
            "message": PublicIn(4, 64),
            "len": LengthOf("message"),
            "key": SecretIn(self.SECRETKEYBYTES),
        }

    def check_result(self, input_: Input, stack_result: bytes) -> None:
        # get the result from the stack
        result_len = int.from_bytes(input_.get_arg("result_len", stack_result), "little")
        result = input_.get_arg("result", stack_result)

        # get the real result
        c = ctypes.CDLL("targets/libsodium.so")
        message = input_.get_arg("message")
        key = input_.get_arg("key")
        signed_message = ctypes.create_string_buffer(len(message) + self.BYTES)
        signed_message_len = ctypes.c_ulonglong()
        c.crypto_sign_ed25519(signed_message, ctypes.byref(signed_message_len),
                              message, len(message), key)
        signed_message = bytes(signed_message)[:signed_message_len.value]

        if result != signed_message:
            LOGGER.emulation_error(signed_message, result)



def get_input_generator(stack_addr, stack_size) -> InputGenerator:
    options = {
        "victim1": CacheTransmit1InputGenerator,
        "victim2": CacheTransmit2InputGenerator,
    	"victim3": CacheTransmit3InputGenerator,
    	"streamxor": StreamXorInputGenerator,
    	"sha512": SHA512InputGenerator,
    	"ed25519": Ed25519InputGenerator,
    	"salsa": SalsaInputGenerator,
        "poly1305": Poly1305InputGenerator,
        "secretbox": SecretBoxInputGenerator,
        "case_1": SpectreCase1InputGenerator,
        "case_2": SpectreCase2InputGenerator,
        "case_3": SpectreCase3InputGenerator,
        "case_4": SpectreCase4InputGenerator,
        "case_5": SpectreCase5InputGenerator,
        "case_6": SpectreCase6InputGenerator,
        "case_7": SpectreCase7InputGenerator,
        "case_8": SpectreCase8InputGenerator,
        "case_9": SpectreCase9InputGenerator,
        "case_9_bis": SpectreCase9bisInputGenerator,
        "case_10": SpectreCase10InputGenerator,
        "case_11": SpectreCase11InputGenerator,
        "case_11gcc": SpectreCase11gccInputGenerator,
        "case_11ker": SpectreCase11kerInputGenerator,
        "case_11sub": SpectreCase11subInputGenerator,
        "case_12": SpectreCase12InputGenerator,
        "case_13": SpectreCase13InputGenerator,
        "case_14": SpectreCase14InputGenerator,
        "encipher": TeaInputGenerator,
        "lightslh": lightslhInputGenerator
        
    }
    if CONF.algorithm not in options:
        raise ConfigException("unknown program in config.py")
    return options[CONF.algorithm](stack_addr, stack_size)
