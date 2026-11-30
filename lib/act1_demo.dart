import 'package:flutter/material.dart';
import 'state/activity_store.dart';


void main(){
    runApp(const MaterialApp(
      home: Scaffold(body: Center(child:Text('Check in Terminal'))),
    ));
    checkCases();
  }


Future<void> checkCases() async {
    for (final fail in [false, true]) {
        try {
            await ActivityStore().fakeSubmit(fail: fail);
            print('fail=$fail : sucessfully');
          } catch (error) {
              print('fail=$fail: error $error');
            }
      }
  }
