When the app saves a copy of your data, it will encrypt the information on your phone first using a key made from your password. Therefore, nobody else is able to read it, including our team or server.


**How the key is made**

At sign-in and sign-up, your password and account ID are used to make a key, using a method called PBKDF2. This makes sure that people with the same passwords will have different keys and that guessing passwords will take longer.

**Where the key is kept**

The key is saved in your iPhone Keychain, the phone's built in safe storage for passwords and keys. Therefore, your sensitive information is saved on your phone only and not copied to iCloud or your other devices. Once you sign out, it is deleted.

**How your data is protected**

Before saving your data, the app encrypts your data with AES-256-GCM. This will detect if your information has been edited and refuse to open the information.
The server can't read read you rinformation because it never has the key. It also refuses to save any information that isn't encrypted.
Encryption is also consistent that if you log in to the same account with a different device the password makes the same key there, so your data still opens.

**What we tested**

A readable save was refused while an encrypted one was accepted.
The stored information didn't contain the person's name.
Only the right password will allow for access to data.

**Limitations**

Resetting your password can cause for you to lose data. Since the key comes from you password, your new password can't open data with the old one. The app re-saves the copy with your new key, but if you decide to reset on a phone without a copy, your data starts fresh.
